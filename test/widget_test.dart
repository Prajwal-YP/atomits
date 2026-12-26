import 'package:atomits/data/streak_calculator.dart';
import 'package:atomits/models/app_theme.dart';
import 'package:atomits/models/habit.dart';
import 'package:atomits/services/transfer_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StreakCalculator', () {
    test('calculates current streak, best streak, and 30-day consistency', () {
      final today = DateTime(2026, 12, 26);
      final dates = <String>{
        // Current 3-day streak
        '2026-12-26',
        '2026-12-25',
        '2026-12-24',
        // Older 5-day best streak
        '2026-12-10',
        '2026-12-11',
        '2026-12-12',
        '2026-12-13',
        '2026-12-14',
      };

      final stats = StreakCalculator.calculate(dates, today: today);
      expect(stats.currentStreak, 3);
      expect(stats.bestStreak, 5);
      expect(stats.totalCompleted, 8);
      expect(stats.consistencyPercent, ((8 / 30) * 100).round());
    });

    test('counts streak from yesterday if today not yet logged', () {
      final today = DateTime(2026, 12, 26);
      final dates = <String>{'2026-12-25', '2026-12-24', '2026-12-23'};
      final stats = StreakCalculator.calculate(dates, today: today);
      expect(stats.currentStreak, 3);
    });

    test('builds aligned Monday-first calendar cells', () {
      final cells = StreakCalculator.monthCalendarCells(2026, 12);
      expect(cells.length % 7, 0);
      // Dec 1, 2026 is a Tuesday -> index 1
      expect(cells[0], isNull);
      expect(cells[1]?.day, 1);
      expect(cells.where((d) => d != null).length, 31);
    });
  });

  group('TransferService encryption & envelopes', () {
    final transfer = TransferService();
    final samplePayload = BackupPayload(
      scope: 'selected',
      exportedAt: DateTime(2026, 12, 26, 8, 30),
      habits: [
        Habit(
          id: 'h-1',
          title: 'Morning Walk',
          emoji: '🚶',
          sign: HabitSign.positive,
          privacyLockEnabled: false,
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 26),
        ),
        Habit(
          id: 'h-2',
          title: 'Private Journal',
          emoji: '📖',
          sign: HabitSign.positive,
          privacyLockEnabled: true,
          note: 'Keep blurred',
          createdAt: DateTime(2026, 12, 2),
          updatedAt: DateTime(2026, 12, 26),
        ),
      ],
      logs: [
        HabitLog(
          habitId: 'h-1',
          dateKey: '2026-12-26',
          completed: true,
          updatedAt: DateTime(2026, 12, 26),
        ),
      ],
      profile: const UserProfile(name: 'Alex', gender: 'Male'),
    );

    test('round-trips unencrypted backup envelope', () async {
      final encoded = await transfer.encodeEnvelope(samplePayload);
      final decoded = await transfer.decodeEnvelope(encoded);
      expect(decoded.needsPassword, isFalse);
      expect(decoded.payload, isNotNull);
      expect(decoded.payload!.habits.length, 2);
      expect(decoded.payload!.habits[1].privacyLockEnabled, isTrue);
      expect(decoded.payload!.logs.length, 1);
      expect(decoded.payload!.profile?.name, 'Alex');
    });

    test('round-trips AES-256-GCM password-encrypted backup envelope', () async {
      final encoded = await transfer.encodeEnvelope(
        samplePayload,
        password: 'strong-secret-password',
      );
      expect(encoded.contains('Private Journal'), isFalse);

      final missingPwd = await transfer.decodeEnvelope(encoded);
      expect(missingPwd.needsPassword, isTrue);
      expect(missingPwd.payload, isNull);

      final wrongPwd = await transfer.decodeEnvelope(
        encoded,
        password: 'wrong-password',
      );
      expect(wrongPwd.needsPassword, isTrue);
      expect(wrongPwd.payload, isNull);
      expect(wrongPwd.errorMessage, isNotNull);

      final ok = await transfer.decodeEnvelope(
        encoded,
        password: 'strong-secret-password',
      );
      expect(ok.payload, isNotNull);
      expect(ok.payload!.habits.length, 2);
      expect(ok.payload!.habits[1].title, 'Private Journal');
    });
  });

  group('Theme presets', () {
    test('includes Pure AMOLED Black, Rose Gold Luxe, and Pearl Glass', () {
      final names = AppThemePreset.all.map((t) => t.name).toList();
      expect(names, contains('Pure AMOLED Black'));
      expect(names, contains('Rose Gold Luxe'));
      expect(names, contains('Obsidian Aurora'));
      expect(names, contains('Pearl Glass'));
    });
  });
}
