import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../data/streak_calculator.dart';
import '../models/habit.dart';
import '../state/app_controller.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/habit_editor_sheet.dart';

class HabitDetailScreen extends StatefulWidget {
  const HabitDetailScreen({
    super.key,
    required this.controller,
    required this.habitId,
    required this.onExportHabit,
  });

  final AppController controller;
  final String habitId;
  final ValueChanged<Habit> onExportHabit;

  @override
  State<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends State<HabitDetailScreen> {
  late DateTime _displayedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _displayedMonth = DateTime(now.year, now.month, 1);
  }

  Future<void> _togglePrivacyLock(Habit habit) async {
    if (habit.privacyLockEnabled) {
      final res = await widget.controller.disablePrivacyLockForHabit(habit);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.success
                ? 'Privacy Lock turned off for this habit.'
                : (res.message ?? 'Privacy Lock remains ON.'),
          ),
        ),
      );
    } else {
      await widget.controller.enablePrivacyLockForHabit(habit);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Privacy Lock enabled. This card will blur automatically.'),
        ),
      );
      Navigator.of(context).pop();
    }
  }

  Future<void> _confirmDelete(Habit habit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final theme = widget.controller.theme;
        return AlertDialog(
          backgroundColor: theme.isDark ? const Color(0xFF141B26) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(
            'Delete "${habit.title}"?',
            style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w700),
          ),
          content: Text(
            'Its check-in history will be removed. You can undo right after deleting.',
            style: TextStyle(color: theme.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('Cancel', style: TextStyle(color: theme.textSecondary)),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(
                'Delete',
                style: TextStyle(
                  color: theme.negativeColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await widget.controller.deleteHabit(habit);
    if (!mounted) return;
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Deleted "${habit.title}"'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: widget.controller.undoLastDelete,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final habitIndex = widget.controller.habits
            .indexWhere((h) => h.id == widget.habitId);
        if (habitIndex == -1) {
          return const Scaffold(body: SizedBox.shrink());
        }
        final habit = widget.controller.habits[habitIndex];
        final theme = widget.controller.theme;
        final accent = widget.controller.accent;
        final signColor = theme.colorForSign(habit.sign);
        final completedDates = widget.controller.completedDatesFor(habit.id);
        final stats = StreakCalculator.calculate(completedDates);
        final monthCells = StreakCalculator.monthCalendarCells(
          _displayedMonth.year,
          _displayedMonth.month,
        );
        final todayKey = toDateKey(DateTime.now());

        return Scaffold(
          backgroundColor: theme.background,
          body: AuroraBackground(
            theme: theme,
            accent: accent,
            animate: widget.controller.glowAnimationsEnabled,
            tintOverride: signColor,
            child: SafeArea(
              child: Column(
                children: [
                  // Top bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(
                            Icons.chevron_left_rounded,
                            size: 30,
                            color: theme.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            color: theme.surfaceElevated,
                            border: Border.all(color: theme.cardBorder),
                          ),
                          child: Text(
                            'Habit Detail',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: theme.textPrimary,
                            ),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Delete habit',
                          onPressed: () => _confirmDelete(habit),
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: theme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                      child: Column(
                        children: [
                          // Hero glass card
                          GlassCard(
                            theme: theme,
                            glossy: widget.controller.glossyReflectionsEnabled,
                            glowColor: signColor,
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 52,
                                      height: 52,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        color: signColor.withValues(alpha: 0.20),
                                        border: Border.all(
                                          color: signColor.withValues(alpha: 0.65),
                                        ),
                                      ),
                                      child: Text(
                                        habit.emoji,
                                        style: const TextStyle(fontSize: 24),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            habit.title,
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w700,
                                              color: theme.textPrimary,
                                              letterSpacing: -0.3,
                                            ),
                                          ),
                                          if (habit.note.isNotEmpty) ...[
                                            const SizedBox(height: 3),
                                            Text(
                                              habit.note,
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: theme.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    SignSegmentedControl(
                                      value: habit.sign,
                                      theme: theme,
                                      onChanged: (s) =>
                                          widget.controller.updateHabitSign(habit, s),
                                    ),
                                    const Spacer(),
                                    GestureDetector(
                                      onTap: () => _togglePrivacyLock(habit),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(14),
                                          color: habit.privacyLockEnabled
                                              ? signColor.withValues(alpha: 0.20)
                                              : (theme.isDark
                                                  ? Colors.white.withValues(alpha: 0.06)
                                                  : const Color(0xFF0F172A)
                                                      .withValues(alpha: 0.05)),
                                          border: Border.all(
                                            color: habit.privacyLockEnabled
                                                ? signColor.withValues(alpha: 0.65)
                                                : theme.cardBorder,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              habit.privacyLockEnabled
                                                  ? Icons.lock_rounded
                                                  : Icons.lock_open_rounded,
                                              size: 14,
                                              color: habit.privacyLockEnabled
                                                  ? signColor
                                                  : theme.textSecondary,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              habit.privacyLockEnabled
                                                  ? 'Lock: ON'
                                                  : 'Lock: OFF',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: habit.privacyLockEnabled
                                                    ? signColor
                                                    : theme.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // 3 sleek stat tiles
                          Row(
                            children: [
                              Expanded(
                                child: _statTile(
                                  theme,
                                  value: '${stats.currentStreak}',
                                  label: 'Streak',
                                  icon: Icons.local_fire_department_rounded,
                                  color: signColor,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _statTile(
                                  theme,
                                  value: '${stats.bestStreak}',
                                  label: 'Best',
                                  icon: Icons.star_outline_rounded,
                                  color: theme.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _statTile(
                                  theme,
                                  value: '${stats.consistencyPercent}%',
                                  label: '30-Day',
                                  icon: Icons.insights_rounded,
                                  color: accent.secondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Luminous Monthly Calendar Heatmap
                          GlassCard(
                            theme: theme,
                            glossy: widget.controller.glossyReflectionsEnabled,
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      DateFormat('MMMM yyyy').format(_displayedMonth),
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: theme.textPrimary,
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => setState(() {
                                        _displayedMonth = DateTime(
                                          _displayedMonth.year,
                                          _displayedMonth.month - 1,
                                          1,
                                        );
                                      }),
                                      icon: Icon(
                                        Icons.chevron_left_rounded,
                                        color: theme.textSecondary,
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => setState(() {
                                        _displayedMonth = DateTime(
                                          _displayedMonth.year,
                                          _displayedMonth.month + 1,
                                          1,
                                        );
                                      }),
                                      icon: Icon(
                                        Icons.chevron_right_rounded,
                                        color: theme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                                      .map(
                                        (d) => Expanded(
                                          child: Center(
                                            child: Text(
                                              d,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: theme.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                                const SizedBox(height: 10),
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: monthCells.length,
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 7,
                                    mainAxisSpacing: 8,
                                    crossAxisSpacing: 8,
                                  ),
                                  itemBuilder: (context, idx) {
                                    final day = monthCells[idx];
                                    if (day == null) return const SizedBox.shrink();
                                    final key = toDateKey(day);
                                    final hit = completedDates.contains(key);
                                    final isToday = key == todayKey;
                                    final isFuture = day.isAfter(DateTime.now());

                                    return GestureDetector(
                                      onTap: isFuture
                                          ? null
                                          : () => widget.controller
                                              .toggleHabitCompletion(habit.id, key),
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 220),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(11),
                                          color: hit
                                              ? signColor.withValues(
                                                  alpha: theme.isDark ? 0.72 : 0.85,
                                                )
                                              : (theme.isDark
                                                  ? Colors.white.withValues(alpha: 0.06)
                                                  : const Color(0xFF0F172A)
                                                      .withValues(alpha: 0.05)),
                                          border: Border.all(
                                            color: isToday
                                                ? theme.textPrimary.withValues(alpha: 0.75)
                                                : (hit
                                                    ? signColor
                                                    : theme.cardBorder),
                                            width: isToday ? 1.4 : 0.7,
                                          ),
                                          boxShadow: hit
                                              ? [
                                                  BoxShadow(
                                                    color: signColor.withValues(alpha: 0.35),
                                                    blurRadius: 10,
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        child: Text(
                                          '${day.day}',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: hit
                                                ? Colors.white
                                                : (isFuture
                                                    ? theme.textSecondary
                                                        .withValues(alpha: 0.35)
                                                    : theme.textPrimary
                                                        .withValues(alpha: 0.8)),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Tap any past day to mark or unmark it',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: theme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),

                          // Action buttons
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 52,
                                  child: GlassCard(
                                    theme: theme,
                                    radius: 26,
                                    padding: EdgeInsets.zero,
                                    onTap: () => HabitEditorSheet.show(
                                      context,
                                      widget.controller,
                                      existing: habit,
                                    ),
                                    child: Center(
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.edit_outlined,
                                            size: 18,
                                            color: theme.textPrimary,
                                          ),
                                          const SizedBox(width: 7),
                                          Text(
                                            'Edit Habit',
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w600,
                                              color: theme.textPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GlossyPillButton(
                                  label: 'Export Habit',
                                  icon: Icons.ios_share_rounded,
                                  height: 52,
                                  gradientColors: [signColor, accent.secondary],
                                  onTap: () {
                                    Navigator.of(context).pop();
                                    widget.onExportHabit(habit);
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _statTile(
    dynamic theme, {
    required String value,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return GlassCard(
      theme: theme,
      radius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: theme.textPrimary,
                ),
              ),
              const Spacer(),
              Icon(icon, size: 17, color: color),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: theme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
