import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import '../data/app_database.dart';
import '../data/preferences_store.dart';
import '../data/streak_calculator.dart';
import '../models/app_theme.dart';
import '../models/habit.dart';
import '../services/auth_service.dart';
import '../services/security_service.dart';

class AppController extends ChangeNotifier {
  AppController({
    AppDatabase? database,
    PreferencesStore? prefs,
    AuthService? authService,
    SecurityService? securityService,
  })  : _db = database ?? AppDatabase.instance,
        _prefs = prefs ?? PreferencesStore(),
        _auth = authService ?? AuthService(),
        _security = securityService ?? SecurityService();

  final AppDatabase _db;
  final PreferencesStore _prefs;
  final AuthService _auth;
  final SecurityService _security;
  final Uuid _uuid = const Uuid();

  bool isInitialized = false;
  bool isOnboarded = false;
  UserProfile? profile;

  // Theme & visual preferences
  AppThemeId themeId = AppThemeId.obsidianAurora;
  AccentGlowId accentId = AccentGlowId.emerald;
  bool glowAnimationsEnabled = true;
  bool glossyReflectionsEnabled = true;
  bool flagSecureEnabled = true;

  // Habits & logs
  List<Habit> habits = [];
  Map<String, Set<String>> completedLogs = {};

  // Active sheet state
  DateTime selectedDate = _todayOnly();
  String activeFilter = 'all'; // all, +, =, -, locked

  // Strictly in-memory: resets automatically on cold start and app pause!
  final Set<String> _unlockedHabitIds = <String>{};
  bool _isAuthenticating = false;
  bool _privacyCurtainActive = false;

  // Deleted habit buffer for Undo
  Habit? _lastDeletedHabit;
  Set<String> _lastDeletedLogs = {};

  bool get isAuthenticating => _isAuthenticating;
  bool get privacyCurtainActive => _privacyCurtainActive;
  bool get hasAnyUnlockedPrivateHabit => _unlockedHabitIds.isNotEmpty;

  AppThemePreset get theme => AppThemePreset.byId(themeId);
  AccentGlow get accent => AccentGlow.byId(accentId);
  ThemeData get materialTheme => theme.buildThemeData(accent);

  String get selectedDateKey => toDateKey(selectedDate);

  static DateTime _todayOnly() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> initialize() async {
    isOnboarded = await _prefs.isOnboarded();
    profile = await _prefs.getProfile();
    themeId = await _prefs.getThemeId();
    accentId = await _prefs.getAccentId();
    glowAnimationsEnabled = await _prefs.getGlowAnimations();
    glossyReflectionsEnabled = await _prefs.getGlossyReflections();
    flagSecureEnabled = await _prefs.getFlagSecure();

    await _security.setSecureFlag(flagSecureEnabled);
    await reloadData();

    // Always start locked on every app open
    _unlockedHabitIds.clear();
    isInitialized = true;
    notifyListeners();
  }

  Future<void> reloadData() async {
    habits = await _db.getAllHabits();
    completedLogs = await _db.getAllCompletedLogs();
    notifyListeners();
  }

  // Lifecycle privacy controls
  void setPrivacyCurtain(bool active) {
    if (_isAuthenticating) return;
    if (_privacyCurtainActive == active) return;
    _privacyCurtainActive = active;
    notifyListeners();
  }

  void relockAllHabits() {
    if (_isAuthenticating) return;
    if (_unlockedHabitIds.isEmpty) return;
    _unlockedHabitIds.clear();
    notifyListeners();
  }

  bool isHabitBlurred(Habit habit) {
    return habit.privacyLockEnabled && !_unlockedHabitIds.contains(habit.id);
  }

  void lockHabitNow(String habitId) {
    if (_unlockedHabitIds.remove(habitId)) {
      HapticFeedback.selectionClick();
      notifyListeners();
    }
  }

  Future<AuthResult> authenticateAndUnlock(Habit habit) async {
    if (!habit.privacyLockEnabled) return const AuthResult(success: true);
    _isAuthenticating = true;
    notifyListeners();
    try {
      final result = await _auth.authenticate(
        reason: 'Verify identity to unblur this private habit card',
      );
      if (result.success) {
        _unlockedHabitIds.add(habit.id);
        HapticFeedback.mediumImpact();
        notifyListeners();
      }
      return result;
    } finally {
      _isAuthenticating = false;
      _privacyCurtainActive = false;
      notifyListeners();
    }
  }

  Future<AuthResult> verifyForAction(String reason) async {
    _isAuthenticating = true;
    notifyListeners();
    try {
      return await _auth.authenticate(reason: reason);
    } finally {
      _isAuthenticating = false;
      _privacyCurtainActive = false;
      notifyListeners();
    }
  }

  /// Disables Privacy Lock for one specific habit — requires fingerprint/device lock confirmation.
  Future<AuthResult> disablePrivacyLockForHabit(Habit habit) async {
    if (!habit.privacyLockEnabled) return const AuthResult(success: true);
    final authResult = await verifyForAction(
      'Confirm identity to turn off Privacy Lock for "${habit.title}"',
    );
    if (!authResult.success) return authResult;

    final updated = habit.copyWith(
      privacyLockEnabled: false,
      updatedAt: DateTime.now(),
    );
    await _db.upsertHabit(updated);
    _unlockedHabitIds.remove(habit.id);
    _replaceHabitInList(updated);
    HapticFeedback.mediumImpact();
    notifyListeners();
    return const AuthResult(success: true);
  }

  /// Enables Privacy Lock for one specific habit immediately and blurs it.
  Future<void> enablePrivacyLockForHabit(Habit habit) async {
    final updated = habit.copyWith(
      privacyLockEnabled: true,
      updatedAt: DateTime.now(),
    );
    await _db.upsertHabit(updated);
    _unlockedHabitIds.remove(habit.id);
    _replaceHabitInList(updated);
    HapticFeedback.mediumImpact();
    notifyListeners();
  }

  // Onboarding & Profile
  Future<void> completeOnboarding(UserProfile userProfile) async {
    profile = userProfile;
    isOnboarded = true;
    await _prefs.saveProfile(userProfile);
    await _prefs.setOnboarded(true);
    HapticFeedback.mediumImpact();
    notifyListeners();
  }

  Future<void> updateProfile(UserProfile updated) async {
    profile = updated;
    await _prefs.saveProfile(updated);
    notifyListeners();
  }

  // Theme & Visual Preferences
  Future<void> setTheme(AppThemeId newTheme, {bool syncDefaultAccent = true}) async {
    themeId = newTheme;
    await _prefs.setThemeId(newTheme);
    if (syncDefaultAccent) {
      accentId = AppThemePreset.byId(newTheme).defaultAccent;
      await _prefs.setAccentId(accentId);
    }
    HapticFeedback.selectionClick();
    notifyListeners();
  }

  Future<void> setAccent(AccentGlowId newAccent) async {
    accentId = newAccent;
    await _prefs.setAccentId(newAccent);
    HapticFeedback.selectionClick();
    notifyListeners();
  }

  Future<void> setGlowAnimations(bool enabled) async {
    glowAnimationsEnabled = enabled;
    await _prefs.setGlowAnimations(enabled);
    notifyListeners();
  }

  Future<void> setGlossyReflections(bool enabled) async {
    glossyReflectionsEnabled = enabled;
    await _prefs.setGlossyReflections(enabled);
    notifyListeners();
  }

  Future<void> setFlagSecure(bool enabled) async {
    flagSecureEnabled = enabled;
    await _prefs.setFlagSecure(enabled);
    await _security.setSecureFlag(enabled);
    notifyListeners();
  }

  // Sheet Filters & Date
  void selectDate(DateTime date) {
    selectedDate = DateTime(date.year, date.month, date.day);
    HapticFeedback.selectionClick();
    notifyListeners();
  }

  void setFilter(String filter) {
    activeFilter = filter;
    HapticFeedback.selectionClick();
    notifyListeners();
  }

  List<Habit> get filteredHabits {
    return habits.where((h) {
      return switch (activeFilter) {
        '+' => h.sign == HabitSign.positive,
        '=' => h.sign == HabitSign.neutral,
        '-' => h.sign == HabitSign.negative,
        'locked' => h.privacyLockEnabled,
        _ => true,
      };
    }).toList();
  }

  int get positiveCount =>
      habits.where((h) => h.sign == HabitSign.positive).length;
  int get neutralCount =>
      habits.where((h) => h.sign == HabitSign.neutral).length;
  int get negativeCount =>
      habits.where((h) => h.sign == HabitSign.negative).length;
  int get lockedCount => habits.where((h) => h.privacyLockEnabled).length;

  int get completedOnSelectedDate {
    final key = selectedDateKey;
    return habits.where((h) => (completedLogs[h.id]?.contains(key) ?? false)).length;
  }

  int get totalCompletedLogsCount =>
      completedLogs.values.fold<int>(0, (sum, set) => sum + set.length);

  bool isCompleted(String habitId, [String? dateKey]) {
    return completedLogs[habitId]?.contains(dateKey ?? selectedDateKey) ?? false;
  }

  Set<String> completedDatesFor(String habitId) =>
      completedLogs[habitId] ?? const <String>{};

  HabitStats statsFor(String habitId) =>
      StreakCalculator.calculate(completedDatesFor(habitId));

  // Habit CRUD
  Future<Habit> addHabit({
    required String title,
    required String emoji,
    required HabitSign sign,
    String note = '',
    bool privacyLockEnabled = false,
  }) async {
    final now = DateTime.now();
    final habit = Habit(
      id: _uuid.v4(),
      title: title.trim(),
      emoji: emoji,
      sign: sign,
      note: note.trim(),
      privacyLockEnabled: privacyLockEnabled,
      sortOrder: habits.length,
      createdAt: now,
      updatedAt: now,
    );
    await _db.upsertHabit(habit);
    habits = [...habits, habit];
    HapticFeedback.mediumImpact();
    notifyListeners();
    return habit;
  }

  Future<void> updateHabit(Habit updated) async {
    final stamped = updated.copyWith(updatedAt: DateTime.now());
    await _db.upsertHabit(stamped);
    _replaceHabitInList(stamped);
    if (!stamped.privacyLockEnabled) {
      _unlockedHabitIds.remove(stamped.id);
    }
    notifyListeners();
  }

  Future<void> updateHabitSign(Habit habit, HabitSign newSign) async {
    if (habit.sign == newSign) return;
    final updated = habit.copyWith(sign: newSign, updatedAt: DateTime.now());
    await _db.upsertHabit(updated);
    _replaceHabitInList(updated);
    HapticFeedback.lightImpact();
    notifyListeners();
  }

  Future<void> toggleHabitCompletion(String habitId, [String? dateKey]) async {
    final key = dateKey ?? selectedDateKey;
    final currentSet = Set<String>.from(completedLogs[habitId] ?? const <String>{});
    final nowCompleted = !currentSet.contains(key);
    if (nowCompleted) {
      currentSet.add(key);
      HapticFeedback.lightImpact();
    } else {
      currentSet.remove(key);
      HapticFeedback.selectionClick();
    }
    completedLogs[habitId] = currentSet;
    notifyListeners();
    await _db.setLog(habitId, key, nowCompleted);
  }

  Future<void> deleteHabit(Habit habit) async {
    _lastDeletedHabit = habit;
    _lastDeletedLogs = Set<String>.from(completedLogs[habit.id] ?? const {});
    await _db.deleteHabit(habit.id);
    habits = habits.where((h) => h.id != habit.id).toList();
    completedLogs.remove(habit.id);
    _unlockedHabitIds.remove(habit.id);
    HapticFeedback.mediumImpact();
    notifyListeners();
  }

  Future<void> undoLastDelete() async {
    final habit = _lastDeletedHabit;
    if (habit == null) return;
    await _db.upsertHabit(habit);
    for (final dateKey in _lastDeletedLogs) {
      await _db.setLog(habit.id, dateKey, true);
    }
    _lastDeletedHabit = null;
    _lastDeletedLogs = {};
    await reloadData();
  }

  // Backup / Export / Import
  Future<BackupPayload> buildBackupPayload({
    required bool fullBackup,
    required Set<String> selectedHabitIds,
    required bool includeHistory,
    required bool includeProfile,
  }) async {
    final targetHabits = fullBackup
        ? habits
        : habits.where((h) => selectedHabitIds.contains(h.id)).toList();
    final targetIds = targetHabits.map((h) => h.id).toList();
    final logs = includeHistory ? await _db.getLogsForHabits(targetIds) : <HabitLog>[];

    return BackupPayload(
      scope: fullBackup ? 'full' : 'selected',
      habits: targetHabits,
      logs: logs,
      profile: (fullBackup && includeProfile) ? profile : null,
      exportedAt: DateTime.now(),
    );
  }

  Future<void> importBackup(
    BackupPayload payload,
    ImportConflictMode mode, {
    bool importProfile = false,
  }) async {
    await _db.applyImport(payload, mode);
    if (importProfile && payload.profile != null && payload.profile!.name.isNotEmpty) {
      profile = payload.profile;
      await _prefs.saveProfile(payload.profile!);
    }
    _unlockedHabitIds.clear();
    await reloadData();
  }

  Future<void> clearAllHabitsAndLogs() async {
    await _db.clearAllData();
    habits = [];
    completedLogs = {};
    _unlockedHabitIds.clear();
    notifyListeners();
  }

  void _replaceHabitInList(Habit updated) {
    final idx = habits.indexWhere((h) => h.id == updated.id);
    if (idx != -1) {
      final copy = List<Habit>.from(habits);
      copy[idx] = updated;
      habits = copy;
    }
  }
}
