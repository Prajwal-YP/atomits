import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/habit.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static const _dbName = 'atomits.db';
  static const _dbVersion = 1;
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);
    _db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE habits (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            emoji TEXT NOT NULL,
            sign TEXT NOT NULL,
            note TEXT NOT NULL DEFAULT '',
            privacy_lock_enabled INTEGER NOT NULL DEFAULT 0,
            sort_order INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE habit_logs (
            habit_id TEXT NOT NULL,
            date_key TEXT NOT NULL,
            completed INTEGER NOT NULL DEFAULT 1,
            updated_at TEXT NOT NULL,
            PRIMARY KEY (habit_id, date_key),
            FOREIGN KEY (habit_id) REFERENCES habits (id) ON DELETE CASCADE
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_habit_logs_habit ON habit_logs (habit_id)',
        );
      },
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
    return _db!;
  }

  Future<List<Habit>> getAllHabits() async {
    final db = await database;
    final rows = await db.query('habits', orderBy: 'sort_order ASC, created_at ASC');
    return rows.map(Habit.fromMap).toList();
  }

  Future<Map<String, Set<String>>> getAllCompletedLogs() async {
    final db = await database;
    final rows = await db.query('habit_logs', where: 'completed = 1');
    final map = <String, Set<String>>{};
    for (final row in rows) {
      final habitId = row['habit_id'] as String;
      final dateKey = row['date_key'] as String;
      (map[habitId] ??= <String>{}).add(dateKey);
    }
    return map;
  }

  Future<List<HabitLog>> getLogsForHabits(Iterable<String> habitIds) async {
    final ids = habitIds.toList();
    if (ids.isEmpty) return const [];
    final db = await database;
    final placeholders = List.filled(ids.length, '?').join(',');
    final rows = await db.query(
      'habit_logs',
      where: 'habit_id IN ($placeholders) AND completed = 1',
      whereArgs: ids,
    );
    return rows.map(HabitLog.fromMap).toList();
  }

  Future<void> upsertHabit(Habit habit) async {
    final db = await database;
    await db.insert(
      'habits',
      habit.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteHabit(String id) async {
    final db = await database;
    await db.delete('habits', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setLog(String habitId, String dateKey, bool completed) async {
    final db = await database;
    if (!completed) {
      await db.delete(
        'habit_logs',
        where: 'habit_id = ? AND date_key = ?',
        whereArgs: [habitId, dateKey],
      );
      return;
    }
    await db.insert(
      'habit_logs',
      HabitLog(
        habitId: habitId,
        dateKey: dateKey,
        completed: true,
        updatedAt: DateTime.now(),
      ).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> applyImport(
    BackupPayload payload,
    ImportConflictMode mode,
  ) async {
    final db = await database;
    await db.transaction((txn) async {
      if (mode == ImportConflictMode.replaceAll) {
        await txn.delete('habit_logs');
        await txn.delete('habits');
      }

      for (final habit in payload.habits) {
        final existing = await txn.query(
          'habits',
          where: 'id = ?',
          whereArgs: [habit.id],
          limit: 1,
        );
        if (existing.isEmpty) {
          await txn.insert('habits', habit.toMap());
        } else if (mode == ImportConflictMode.merge ||
            mode == ImportConflictMode.replaceAll) {
          await txn.insert(
            'habits',
            habit.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      final validHabitIds = (await txn.query('habits', columns: ['id']))
          .map((r) => r['id'] as String)
          .toSet();

      for (final log in payload.logs) {
        if (!validHabitIds.contains(log.habitId) || !log.completed) continue;
        await txn.insert(
          'habit_logs',
          log.toMap(),
          conflictAlgorithm: mode == ImportConflictMode.skipDuplicates
              ? ConflictAlgorithm.ignore
              : ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> clearAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('habit_logs');
      await txn.delete('habits');
    });
  }
}
