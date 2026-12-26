import '../models/habit.dart';

class StreakCalculator {
  static HabitStats calculate(
    Set<String> completedDateKeys, {
    DateTime? today,
  }) {
    final now = today ?? DateTime.now();
    final todayDay = DateTime(now.year, now.month, now.day);
    final totalCompleted = completedDateKeys.length;

    // Current streak: counts backwards starting from today (or yesterday if not logged yet today)
    int currentStreak = 0;
    DateTime cursor = todayDay;
    if (!completedDateKeys.contains(toDateKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (completedDateKeys.contains(toDateKey(cursor))) {
      currentStreak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    // Best streak across all recorded dates
    int bestStreak = 0;
    if (completedDateKeys.isNotEmpty) {
      final sorted = completedDateKeys.map(parseDateKey).toList()
        ..sort((a, b) => a.compareTo(b));
      int run = 1;
      bestStreak = 1;
      for (int i = 1; i < sorted.length; i++) {
        final prev = DateTime(sorted[i - 1].year, sorted[i - 1].month, sorted[i - 1].day);
        final curr = DateTime(sorted[i].year, sorted[i].month, sorted[i].day);
        final diff = curr.difference(prev).inDays;
        if (diff == 1) {
          run++;
          if (run > bestStreak) bestStreak = run;
        } else if (diff > 1) {
          run = 1;
        }
      }
    }

    // Consistency over the last 30 days (inclusive of today)
    int hitsLast30 = 0;
    for (int i = 0; i < 30; i++) {
      final key = toDateKey(todayDay.subtract(Duration(days: i)));
      if (completedDateKeys.contains(key)) hitsLast30++;
    }
    final consistency = ((hitsLast30 / 30.0) * 100).round();

    return HabitStats(
      currentStreak: currentStreak,
      bestStreak: bestStreak,
      totalCompleted: totalCompleted,
      consistencyPercent: consistency,
    );
  }

  static List<DateTime> lastSevenDays({DateTime? anchor}) {
    final base = anchor ?? DateTime.now();
    final day = DateTime(base.year, base.month, base.day);
    return List.generate(7, (index) => day.subtract(Duration(days: 6 - index)));
  }

  static List<DateTime?> monthCalendarCells(int year, int month) {
    final first = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final leadingBlanks = first.weekday - 1; // Monday = 0
    final cells = <DateTime?>[
      for (int i = 0; i < leadingBlanks; i++) null,
      for (int d = 1; d <= daysInMonth; d++) DateTime(year, month, d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return cells;
  }
}
