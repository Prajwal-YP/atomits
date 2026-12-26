import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../data/streak_calculator.dart';
import '../models/habit.dart';
import '../state/app_controller.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/habit_card.dart';
import '../widgets/habit_editor_sheet.dart';
import '../widgets/unlock_sheet.dart';
import 'habit_detail_screen.dart';
import 'theme_studio_screen.dart';

class HabitSheetScreen extends StatelessWidget {
  const HabitSheetScreen({
    super.key,
    required this.controller,
    required this.onExportHabit,
  });

  final AppController controller;
  final ValueChanged<Habit> onExportHabit;

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final theme = controller.theme;
    final accent = controller.accent;
    final name = controller.profile?.name.isNotEmpty == true
        ? controller.profile!.name
        : 'Friend';
    final selectedDate = controller.selectedDate;
    final weekDays = StreakCalculator.lastSevenDays();
    final filtered = controller.filteredHabits;
    final total = controller.habits.length;
    final completed = controller.completedOnSelectedDate;
    final progress = total == 0 ? 0.0 : completed / total;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ATOMITS • HABIT TRACK SHEET',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.4,
                                color: theme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${_greeting()}, $name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 27,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.7,
                                color: theme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              DateFormat('EEE, MMM d').format(selectedDate),
                              style: TextStyle(
                                fontSize: 13.5,
                                color: theme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Quick Theme Studio button
                      GestureDetector(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ThemeStudioScreen(controller: controller),
                          ),
                        ),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.surfaceElevated,
                            border: Border.all(color: theme.cardBorder),
                          ),
                          child: ShaderMask(
                            shaderCallback: (bounds) => LinearGradient(
                              colors: [accent.primary, accent.secondary],
                            ).createShader(bounds),
                            child: const Icon(
                              Icons.palette_rounded,
                              size: 20,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Glossy daily score summary card
                  GlassCard(
                    theme: theme,
                    glossy: controller.glossyReflectionsEnabled,
                    padding: const EdgeInsets.fromLTRB(18, 15, 18, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              "TODAY'S SCORE",
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                                color: theme.textSecondary,
                              ),
                            ),
                            const Spacer(),
                            _scoreChip(
                              '+${controller.positiveCount}',
                              theme.positiveColor,
                            ),
                            const SizedBox(width: 10),
                            _scoreChip(
                              '=${controller.neutralCount}',
                              theme.neutralColor,
                            ),
                            const SizedBox(width: 10),
                            _scoreChip(
                              '-${controller.negativeCount}',
                              theme.negativeColor,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          total == 0
                              ? 'Add your first habit below'
                              : '$completed of $total logged',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: theme.textPrimary.withValues(alpha: 0.9),
                          ),
                        ),
                        const SizedBox(height: 10),
                        GlowProgressBar(
                          progress: progress,
                          colors: [accent.primary, accent.secondary],
                          trackColor: theme.isDark
                              ? Colors.white.withValues(alpha: 0.10)
                              : const Color(0xFF0F172A).withValues(alpha: 0.08),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Minimal 7-day horizontal date strip
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: weekDays.map((day) {
                      final isSelected =
                          toDateKey(day) == toDateKey(selectedDate);
                      final anyHit = controller.habits.any(
                        (h) => controller.isCompleted(h.id, toDateKey(day)),
                      );
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => controller.selectDate(day),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(15),
                              color: isSelected
                                  ? (theme.isDark
                                      ? Colors.white.withValues(alpha: 0.12)
                                      : Colors.white)
                                  : Colors.transparent,
                              border: isSelected
                                  ? Border.all(
                                      color: accent.primary.withValues(alpha: 0.7),
                                      width: 1.2,
                                    )
                                  : null,
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: accent.primary.withValues(alpha: 0.25),
                                        blurRadius: 12,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Column(
                              children: [
                                Text(
                                  DateFormat('E').format(day),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: isSelected
                                        ? theme.textPrimary
                                        : theme.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${day.day}',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected
                                        ? theme.textPrimary
                                        : theme.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Container(
                                  width: 4.5,
                                  height: 4.5,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: anyHit
                                        ? accent.primary
                                        : Colors.transparent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Filter pill bar
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterPill('all', 'All', null),
                        const SizedBox(width: 8),
                        _filterPill('+', '+', theme.positiveColor),
                        const SizedBox(width: 8),
                        _filterPill('=', '=', theme.neutralColor),
                        const SizedBox(width: 8),
                        _filterPill('-', '-', theme.negativeColor),
                        const SizedBox(width: 8),
                        _filterPill(
                          'locked',
                          'Locked (${controller.lockedCount})',
                          null,
                          icon: Icons.lock_rounded,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),

          if (filtered.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
              sliver: SliverToBoxAdapter(
                child: GlassCard(
                  theme: theme,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 34,
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent.primary.withValues(alpha: 0.16),
                          border: Border.all(
                            color: accent.primary.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Icon(
                          controller.activeFilter == 'locked'
                              ? Icons.lock_outline_rounded
                              : Icons.auto_awesome_rounded,
                          color: accent.primary,
                          size: 26,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        controller.habits.isEmpty
                            ? 'Build your first scorecard'
                            : 'No habits in this view',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: theme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        controller.habits.isEmpty
                            ? 'Tap + to add daily habits and label each +, =, or -.'
                            : 'Switch filters or add a new habit card.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: theme.textSecondary,
                        ),
                      ),
                      if (controller.habits.isEmpty) ...[
                        const SizedBox(height: 18),
                        GlossyPillButton(
                          label: 'Add First Habit',
                          icon: Icons.add_rounded,
                          height: 46,
                          gradientColors: [accent.primary, accent.secondary],
                          onTap: () => HabitEditorSheet.show(context, controller),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
              sliver: SliverList.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final habit = filtered[index];
                  final isBlurred = controller.isHabitBlurred(habit);
                  return HabitCard(
                    key: ValueKey(habit.id),
                    habit: habit,
                    theme: theme,
                    glossy: controller.glossyReflectionsEnabled,
                    isBlurred: isBlurred,
                    isCompletedSelectedDate: controller.isCompleted(habit.id),
                    completedDates: controller.completedDatesFor(habit.id),
                    selectedDate: selectedDate,
                    onTapCard: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => HabitDetailScreen(
                            controller: controller,
                            habitId: habit.id,
                            onExportHabit: onExportHabit,
                          ),
                        ),
                      );
                    },
                    onTapUnblur: () => UnlockSheet.show(
                      context,
                      controller,
                      habit,
                    ),
                    onTapLockNow: () => controller.lockHabitNow(habit.id),
                    onToggleComplete: () =>
                        controller.toggleHabitCompletion(habit.id),
                    onChangeSign: (sign) =>
                        controller.updateHabitSign(habit, sign),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _scoreChip(String text, Color color) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: color,
      ),
    );
  }

  Widget _filterPill(
    String id,
    String label,
    Color? color, {
    IconData? icon,
  }) {
    final theme = controller.theme;
    final active = controller.activeFilter == id;
    final effectiveColor = color ?? controller.accent.primary;

    return GestureDetector(
      onTap: () => controller.setFilter(id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: label.length == 1 ? 15 : 14,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: active
              ? effectiveColor.withValues(alpha: theme.isDark ? 0.24 : 0.16)
              : (theme.isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.white.withValues(alpha: 0.78)),
          border: Border.all(
            color: active
                ? effectiveColor.withValues(alpha: 0.85)
                : theme.cardBorder,
            width: active ? 1.2 : 0.9,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13.5,
                color: active ? effectiveColor : theme.textSecondary,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: label.length == 1 ? 15 : 13,
                fontWeight: FontWeight.w700,
                color: active
                    ? (color ?? theme.textPrimary)
                    : theme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
