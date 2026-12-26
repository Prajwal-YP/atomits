import 'dart:math' as math;
import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../models/app_theme.dart';
import '../models/habit.dart';

/// Lightweight GPU-only ambient aurora background with optional smooth drift animation.
/// Uses pure RadialGradients — zero heavy video/GIF assets, keeping APK tiny and 60/120fps.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({
    super.key,
    required this.theme,
    required this.accent,
    required this.animate,
    this.tintOverride,
    required this.child,
  });

  final AppThemePreset theme;
  final AccentGlow accent;
  final bool animate;
  final Color? tintOverride;
  final Widget child;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    );
    if (widget.animate) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant AuroraBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final topColor = widget.tintOverride ?? widget.accent.primary;
    final alphaPrimary = t.id == AppThemeId.pureAmoled
        ? 0.20
        : (t.isDark ? 0.26 : 0.34);
    final alphaSecondary = t.id == AppThemeId.pureAmoled
        ? 0.14
        : (t.isDark ? 0.18 : 0.26);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      color: t.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final phase = widget.animate ? _controller.value : 0.25;
                final dx = math.sin(phase * math.pi * 2) * 0.12;
                final dy = math.cos(phase * math.pi * 2) * 0.08;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(-0.55 + dx, -0.82 + dy),
                          radius: 0.95,
                          colors: [
                            topColor.withValues(alpha: alphaPrimary),
                            topColor.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(0.75 - dx, -0.58 - dy),
                          radius: 0.85,
                          colors: [
                            t.auroraTwo.withValues(alpha: alphaSecondary),
                            t.auroraTwo.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(0.35 + dy, 0.85 - dx),
                          radius: 0.90,
                          colors: [
                            t.auroraThree.withValues(
                              alpha: t.id == AppThemeId.pureAmoled ? 0.09 : 0.12,
                            ),
                            t.auroraThree.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

/// Sleek frosted glass card with subtle 1px specular top edge reflection.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.theme,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.glossy = true,
    this.blurSigma = 0,
    this.borderColor,
    this.fillOverride,
    this.glowColor,
    this.onTap,
  });

  final AppThemePreset theme;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool glossy;
  final double blurSigma;
  final Color? borderColor;
  final Color? fillOverride;
  final Color? glowColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    final effectiveBorder = borderColor ?? theme.cardBorder;

    Widget content = Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        color: fillOverride ?? theme.surface,
        gradient: glossy
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: theme.isDark
                    ? [
                        Colors.white.withValues(alpha: 0.075),
                        Colors.white.withValues(alpha: 0.015),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.92),
                        Colors.white.withValues(alpha: 0.72),
                      ],
              )
            : null,
        border: Border.all(color: effectiveBorder, width: 1.0),
        boxShadow: [
          if (glowColor != null)
            BoxShadow(
              color: glowColor!.withValues(alpha: theme.isDark ? 0.20 : 0.16),
              blurRadius: 22,
              spreadRadius: -4,
              offset: const Offset(0, 8),
            )
          else if (!theme.isDark)
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.06),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
        ],
      ),
      child: Stack(
        children: [
          if (glossy)
            Positioned(
              left: radius * 0.65,
              right: radius * 0.65,
              top: 0,
              height: 1.1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      theme.specularTop,
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          Padding(padding: padding, child: child),
        ],
      ),
    );

    if (blurSigma > 0) {
      content = ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: content,
        ),
      );
    } else {
      content = ClipRRect(borderRadius: borderRadius, child: content);
    }

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: borderRadius,
          onTap: onTap,
          child: content,
        ),
      );
    }
    return content;
  }
}

class GlossyPillButton extends StatelessWidget {
  const GlossyPillButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.gradientColors,
    this.icon,
    this.height = 54,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onTap;
  final List<Color> gradientColors;
  final IconData? icon;
  final double height;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null || isLoading;
    return Opacity(
      opacity: disabled ? 0.55 : 1.0,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(height / 2),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradientColors,
          ),
          boxShadow: [
            BoxShadow(
              color: gradientColors.first.withValues(alpha: 0.36),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(height / 2),
            onTap: disabled ? null : onTap,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: 0,
                  left: 24,
                  right: 24,
                  height: 1.2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colors.white.withValues(alpha: 0.65),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.3,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (icon != null) ...[
                              Icon(icon, color: Colors.white, size: 20),
                              const SizedBox(width: 8),
                            ],
                            Text(
                              label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.1,
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tactile glowing segmented control for Atomic Habits scorecard signs: [ + ] [ = ] [ - ]
class SignSegmentedControl extends StatelessWidget {
  const SignSegmentedControl({
    super.key,
    required this.value,
    required this.theme,
    required this.onChanged,
    this.compact = true,
  });

  final HabitSign value;
  final AppThemePreset theme;
  final ValueChanged<HabitSign> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final pillHeight = compact ? 34.0 : 42.0;
    final segmentWidth = compact ? 34.0 : 54.0;

    return Container(
      height: pillHeight,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: theme.isDark
            ? Colors.white.withValues(alpha: 0.06)
            : const Color(0xFF0F172A).withValues(alpha: 0.055),
        border: Border.all(color: theme.cardBorder, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: HabitSign.values.map((sign) {
          final selected = value == sign;
          final color = theme.colorForSign(sign);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(sign),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              width: segmentWidth,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                color: selected
                    ? color.withValues(alpha: theme.isDark ? 0.28 : 0.18)
                    : Colors.transparent,
                border: selected
                    ? Border.all(color: color.withValues(alpha: 0.72), width: 1)
                    : null,
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: color.withValues(alpha: 0.30),
                          blurRadius: 10,
                          spreadRadius: -1,
                        ),
                      ]
                    : null,
              ),
              child: Text(
                compact ? sign.symbol : '${sign.symbol} ${sign.label}',
                style: TextStyle(
                  fontSize: compact ? 16 : 13,
                  fontWeight: FontWeight.w800,
                  color: selected ? color : theme.textSecondary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class GlowProgressBar extends StatelessWidget {
  const GlowProgressBar({
    super.key,
    required this.progress,
    required this.colors,
    required this.trackColor,
    this.height = 7,
  });

  final double progress;
  final List<Color> colors;
  final Color trackColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final targetWidth = constraints.maxWidth * clamped;
        return Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(height),
            color: trackColor,
          ),
          alignment: Alignment.centerLeft,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            height: height,
            width: clamped == 0 ? 0 : math.max(height, targetWidth),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(height),
              gradient: LinearGradient(colors: colors),
              boxShadow: [
                if (clamped > 0)
                  BoxShadow(
                    color: colors.first.withValues(alpha: 0.48),
                    blurRadius: 10,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
