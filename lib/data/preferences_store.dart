import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_theme.dart';
import '../models/habit.dart';

class PreferencesStore {
  static const _kOnboarded = 'atomits_onboarded';
  static const _kProfile = 'atomits_profile';
  static const _kThemeId = 'atomits_theme_id';
  static const _kAccentId = 'atomits_accent_id';
  static const _kGlowAnimations = 'atomits_glow_animations';
  static const _kGlossyReflections = 'atomits_glossy_reflections';
  static const _kFlagSecure = 'atomits_flag_secure';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<bool> isOnboarded() async => (await _getPrefs()).getBool(_kOnboarded) ?? false;

  Future<void> setOnboarded(bool value) async {
    await (await _getPrefs()).setBool(_kOnboarded, value);
  }

  Future<UserProfile?> getProfile() async {
    final raw = (await _getPrefs()).getString(_kProfile);
    if (raw == null || raw.isEmpty) return null;
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    await (await _getPrefs()).setString(_kProfile, profile.toRawJson());
  }

  Future<AppThemeId> getThemeId() async {
    final idx = (await _getPrefs()).getInt(_kThemeId) ?? 0;
    if (idx < 0 || idx >= AppThemeId.values.length) {
      return AppThemeId.obsidianAurora;
    }
    return AppThemeId.values[idx];
  }

  Future<void> setThemeId(AppThemeId id) async {
    await (await _getPrefs()).setInt(_kThemeId, id.index);
  }

  Future<AccentGlowId> getAccentId() async {
    final idx = (await _getPrefs()).getInt(_kAccentId) ?? 0;
    if (idx < 0 || idx >= AccentGlowId.values.length) {
      return AccentGlowId.emerald;
    }
    return AccentGlowId.values[idx];
  }

  Future<void> setAccentId(AccentGlowId id) async {
    await (await _getPrefs()).setInt(_kAccentId, id.index);
  }

  Future<bool> getGlowAnimations() async =>
      (await _getPrefs()).getBool(_kGlowAnimations) ?? true;

  Future<void> setGlowAnimations(bool value) async {
    await (await _getPrefs()).setBool(_kGlowAnimations, value);
  }

  Future<bool> getGlossyReflections() async =>
      (await _getPrefs()).getBool(_kGlossyReflections) ?? true;

  Future<void> setGlossyReflections(bool value) async {
    await (await _getPrefs()).setBool(_kGlossyReflections, value);
  }

  Future<bool> getFlagSecure() async =>
      (await _getPrefs()).getBool(_kFlagSecure) ?? true;

  Future<void> setFlagSecure(bool value) async {
    await (await _getPrefs()).setBool(_kFlagSecure, value);
  }

  Future<void> clearAll() async {
    await (await _getPrefs()).clear();
  }
}
