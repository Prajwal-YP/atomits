import 'dart:convert';

enum HabitSign {
  positive('+'),
  neutral('='),
  negative('-');

  const HabitSign(this.symbol);
  final String symbol;

  String get label => switch (this) {
        HabitSign.positive => 'Good',
        HabitSign.neutral => 'Neutral',
        HabitSign.negative => 'Bad',
      };

  static HabitSign fromSymbol(String value) {
    return switch (value) {
      '+' || 'positive' => HabitSign.positive,
      '-' || 'negative' => HabitSign.negative,
      _ => HabitSign.neutral,
    };
  }
}

enum ImportConflictMode { merge, skipDuplicates, replaceAll }

class Habit {
  const Habit({
    required this.id,
    required this.title,
    required this.emoji,
    required this.sign,
    this.note = '',
    this.privacyLockEnabled = false,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String emoji;
  final HabitSign sign;
  final String note;
  final bool privacyLockEnabled;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  Habit copyWith({
    String? id,
    String? title,
    String? emoji,
    HabitSign? sign,
    String? note,
    bool? privacyLockEnabled,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      emoji: emoji ?? this.emoji,
      sign: sign ?? this.sign,
      note: note ?? this.note,
      privacyLockEnabled: privacyLockEnabled ?? this.privacyLockEnabled,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'emoji': emoji,
        'sign': sign.symbol,
        'note': note,
        'privacy_lock_enabled': privacyLockEnabled ? 1 : 0,
        'sort_order': sortOrder,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory Habit.fromMap(Map<String, dynamic> map) {
    final now = DateTime.now();
    return Habit(
      id: map['id'] as String,
      title: map['title'] as String? ?? 'Untitled Habit',
      emoji: map['emoji'] as String? ?? '✨',
      sign: HabitSign.fromSymbol(map['sign'] as String? ?? '='),
      note: map['note'] as String? ?? '',
      privacyLockEnabled: (map['privacy_lock_enabled'] is bool)
          ? map['privacy_lock_enabled'] as bool
          : (map['privacy_lock_enabled'] as int? ?? 0) == 1,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? now,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'emoji': emoji,
        'sign': sign.symbol,
        'note': note,
        'privacy_lock_enabled': privacyLockEnabled,
        'sort_order': sortOrder,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };
}

class HabitLog {
  const HabitLog({
    required this.habitId,
    required this.dateKey,
    required this.completed,
    required this.updatedAt,
  });

  final String habitId;
  final String dateKey; // yyyy-MM-dd
  final bool completed;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() => {
        'habit_id': habitId,
        'date_key': dateKey,
        'completed': completed ? 1 : 0,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory HabitLog.fromMap(Map<String, dynamic> map) {
    return HabitLog(
      habitId: map['habit_id'] as String,
      dateKey: map['date_key'] as String,
      completed: (map['completed'] is bool)
          ? map['completed'] as bool
          : (map['completed'] as int? ?? 0) == 1,
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'habit_id': habitId,
        'date_key': dateKey,
        'completed': completed,
        'updated_at': updatedAt.toIso8601String(),
      };
}

class UserProfile {
  const UserProfile({
    required this.name,
    this.gender = 'Prefer not to say',
    this.dateOfBirth,
  });

  final String name;
  final String gender;
  final DateTime? dateOfBirth;

  UserProfile copyWith({
    String? name,
    String? gender,
    DateTime? dateOfBirth,
    bool clearDob = false,
  }) {
    return UserProfile(
      name: name ?? this.name,
      gender: gender ?? this.gender,
      dateOfBirth: clearDob ? null : (dateOfBirth ?? this.dateOfBirth),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'gender': gender,
        'date_of_birth': dateOfBirth?.toIso8601String(),
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final dobRaw = json['date_of_birth'] as String?;
    return UserProfile(
      name: (json['name'] as String? ?? '').trim(),
      gender: json['gender'] as String? ?? 'Prefer not to say',
      dateOfBirth: dobRaw != null ? DateTime.tryParse(dobRaw) : null,
    );
  }

  String toRawJson() => jsonEncode(toJson());
}

class BackupPayload {
  const BackupPayload({
    required this.scope,
    required this.habits,
    required this.logs,
    this.profile,
    required this.exportedAt,
  });

  final String scope; // 'full' or 'selected'
  final List<Habit> habits;
  final List<HabitLog> logs;
  final UserProfile? profile;
  final DateTime exportedAt;

  Map<String, dynamic> toJson() => {
        'scope': scope,
        'exported_at': exportedAt.toIso8601String(),
        'habits': habits.map((h) => h.toJson()).toList(),
        'logs': logs.map((l) => l.toJson()).toList(),
        if (profile != null) 'profile': profile!.toJson(),
      };

  factory BackupPayload.fromJson(Map<String, dynamic> json) {
    final habitsJson = (json['habits'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final logsJson =
        (json['logs'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    final profileRaw = json['profile'] as Map<String, dynamic>?;
    return BackupPayload(
      scope: json['scope'] as String? ?? 'selected',
      habits: habitsJson.map(Habit.fromMap).toList(),
      logs: logsJson.map(HabitLog.fromMap).toList(),
      profile: profileRaw != null ? UserProfile.fromJson(profileRaw) : null,
      exportedAt: DateTime.tryParse(json['exported_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class HabitStats {
  const HabitStats({
    required this.currentStreak,
    required this.bestStreak,
    required this.totalCompleted,
    required this.consistencyPercent,
  });

  final int currentStreak;
  final int bestStreak;
  final int totalCompleted;
  final int consistencyPercent;
}

String toDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime parseDateKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return DateTime.now();
  return DateTime(
    int.tryParse(parts[0]) ?? 2026,
    int.tryParse(parts[1]) ?? 1,
    int.tryParse(parts[2]) ?? 1,
  );
}
