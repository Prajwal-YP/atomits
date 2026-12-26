import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../data/streak_calculator.dart';
import '../models/app_theme.dart';
import '../models/habit.dart';
import 'glass_widgets.dart';

class HabitCard extends StatelessWidget {
  const HabitCard({
    super.key,
    required this.habit,
    required this.theme,
    required this.glossy,
    required this.isBlurred,
    required this.isCompletedSelectedDate,
    required this.completedDates,
    required this.selectedDate,
    required this.onTapCard,
    required this.onTapUnblur,
    required this.onTapLockNow,
    required this.onToggleComplete,
    required this.onChangeSign,
  });

  final Habit habit;
  final AppThemePreset theme;
  final bool glossy;
  final bool isBlurred;
  final bool isCompletedSelectedDate;
  final Set<String> completedDates;
  final DateTime selectedDate;
  final VoidCallback onTapCard;
  final VoidCallback onTapUnblur;
  final VoidCallback onTapLockNow;
  final VoidCallback onToggleComplete;
  final ValueChanged<HabitSign> onChangeSign;

  @override
  Widget build(BuildContext context) {
    final signColor = theme.colorForSign(habit.sign);
    final stats = StreakCalculator.calculate(completedDates);
    final weekDays = StreakCalculator.lastSevenDays(anchor: selectedDate);
    final borderRadius = BorderRadius.circular(22);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      child: Stack(
        children: [
          GlassCard(
            theme: theme,
            glossy: glossy,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
            borderColor: habit.privacyLockEnabled && !isBlurred
                ? signColor.withValues(alpha: 0.35)
                : theme.cardBorder,
            glowColor: isBlurred ? null : (isCompletedSelectedDate ? signColor : null),
            onTap: isBlurred ? onTapUnblur : onTapCard,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Daily check-in tactile badge
                    GestureDetector(
                      onTap: isBlurred ? onTapUnblur : onToggleComplete,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutBack,
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: isCompletedSelectedDate
                              ? signColor.withValues(alpha: theme.isDark ? 0.25 : 0.16)
                              : (theme.isDark
                                  ? Colors.white.withValues(alpha: 0.06)
                                  : const Color(0xFF0F172A).withValues(alpha: 0.05)),
                          border: Border.all(
                            color: isCompletedSelectedDate
                                ? signColor.withValues(alpha: 0.8)
                                : theme.cardBorder,
                            width: isCompletedSelectedDate ? 1.4 : 0.9,
                          ),
                          boxShadow: isCompletedSelectedDate
                              ? [
                                  BoxShadow(
                                    color: signColor.withValues(alpha: 0.32),
                                    blurRadius: 12,
                                  ),
                                ]
                              : null,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Text(
                              habit.emoji,
                              style: const TextStyle(fontSize: 20),
                            ),
                            if (isCompletedSelectedDate)
                              Positioned(
                                right: 2,
                                bottom: 2,
                                child: Container(
                                  width: 15,
                                  height: 15,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: signColor,
                                    border: Border.all(
                                      color: theme.background,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    size: 10,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            habit.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: theme.textPrimary,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              if (habit.privacyLockEnabled) ...[
                                Icon(
                                  Icons.lock_open_rounded,
                                  size: 12,
                                  color: signColor,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                stats.currentStreak > 0
                                    ? '${stats.currentStreak}d streak'
                                    : (habit.sign == HabitSign.positive
                                        ? 'Tap icon to log'
                                        : '${habit.sign.label} habit'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: stats.currentStreak > 0
                                      ? signColor
                                      : theme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SignSegmentedControl(
                      value: habit.sign,
                      theme: theme,
                      onChanged: isBlurred ? (_) {} : onChangeSign,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    // 7-day mini consistency dot strip
                    Row(
                      children: weekDays.map((day) {
                        final hit = completedDates.contains(toDateKey(day));
                        return Container(
                          width: 9,
                          height: 9,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: hit
                                ? signColor
                                : (theme.isDark
                                    ? Colors.white.withValues(alpha: 0.12)
                                    : const Color(0xFF0F172A).withValues(alpha: 0.10)),
                            boxShadow: hit
                                ? [
                                    BoxShadow(
                                      color: signColor.withValues(alpha: 0.45),
                                      blurRadius: 6,
                                    ),
                                  ]
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const Spacer(),
                    if (habit.privacyLockEnabled && !isBlurred)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onTapLockNow,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: theme.isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : const Color(0xFF0F172A).withValues(alpha: 0.06),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.visibility_off_rounded,
                                size: 13,
                                color: theme.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Blur',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: theme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Text(
                        isCompletedSelectedDate ? 'Logged ✓' : 'Pending',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isCompletedSelectedDate
                              ? signColor
                              : theme.textSecondary,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Frosted privacy blur curtain when locked
          if (isBlurred)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: borderRadius,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: borderRadius,
                    onTap: onTapUnblur,
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: borderRadius,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: theme.isDark
                                ? [
                                    Colors.white.withValues(alpha: 0.10),
                                    theme.background.withValues(alpha: 0.45),
                                  ]
                                : [
                                    Colors.white.withValues(alpha: 0.65),
                                    Colors.white.withValues(alpha: 0.42),
                                  ],
                          ),
                          border: Border.all(
                            color: theme.specularTop.withValues(alpha: 0.65),
                            width: 1.0,
                          ),
                        ),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              color: theme.isDark
                                  ? const Color(0xCC0D131D)
                                  : const Color(0xEBFFFFFF),
                              border: Border.all(
                                color: theme.specularTop.withValues(alpha: 0.55),
                                width: 0.9,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.20),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.lock_rounded,
                                  size: 16,
                                  color: theme.textPrimary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Private • Tap to unblur',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: theme.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.fingerprint_rounded,
                                  size: 16,
                                  color: theme.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
