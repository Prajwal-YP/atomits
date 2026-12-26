import 'package:material_ui/material_ui.dart';
import '../models/habit.dart';
import '../state/app_controller.dart';
import 'glass_widgets.dart';

class UnlockSheet extends StatefulWidget {
  const UnlockSheet({
    super.key,
    required this.controller,
    required this.habit,
  });

  final AppController controller;
  final Habit habit;

  static Future<bool> show(
    BuildContext context,
    AppController controller,
    Habit habit,
  ) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => UnlockSheet(controller: controller, habit: habit),
    );
    return result ?? false;
  }

  @override
  State<UnlockSheet> createState() => _UnlockSheetState();
}

class _UnlockSheetState extends State<UnlockSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  bool _busy = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    // Launch biometric prompt smoothly right after the sheet renders.
    WidgetsBinding.instance.addPostFrameCallback((_) => _attemptUnlock());
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _attemptUnlock() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    final res = await widget.controller.authenticateAndUnlock(widget.habit);
    if (!mounted) return;
    if (res.success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _busy = false;
        _statusMessage = res.message;
      });
    }
  }

  Future<void> _disableLockForHabit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    final res = await widget.controller.disablePrivacyLockForHabit(widget.habit);
    if (!mounted) return;
    if (res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Privacy Lock turned off for this habit card.'),
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _busy = false;
        _statusMessage = res.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.controller.theme;
    final accent = widget.controller.accent;

    return GlassCard(
      theme: theme,
      radius: 32,
      blurSigma: 24,
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
      fillOverride: theme.isDark
          ? const Color(0xE80D121C)
          : const Color(0xF5FFFFFF),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4.5,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: theme.textSecondary.withValues(alpha: 0.35),
              ),
            ),
            const SizedBox(height: 28),
            // Glowing concentric fingerprint ring
            GestureDetector(
              onTap: _attemptUnlock,
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (context, _) {
                  final scale = 1.0 + (_pulse.value * 0.08);
                  return SizedBox(
                    width: 118,
                    height: 118,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Transform.scale(
                          scale: scale,
                          child: Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: accent.primary.withValues(alpha: 0.25),
                                width: 1.4,
                              ),
                              gradient: RadialGradient(
                                colors: [
                                  accent.primary.withValues(alpha: 0.24),
                                  accent.secondary.withValues(alpha: 0.05),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: 82,
                          height: 82,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: accent.secondary.withValues(alpha: 0.50),
                              width: 1.3,
                            ),
                            color: theme.isDark
                                ? Colors.white.withValues(alpha: 0.07)
                                : Colors.white.withValues(alpha: 0.90),
                          ),
                          child: Icon(
                            Icons.fingerprint_rounded,
                            size: 46,
                            color: theme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Unlock Private Habit',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: theme.textPrimary,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Use fingerprint or device lock to unblur this card',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: theme.textSecondary,
              ),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _statusMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: theme.negativeColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 20),
            GlossyPillButton(
              label: _busy ? 'Verifying…' : 'Use Fingerprint / PIN',
              icon: Icons.lock_open_rounded,
              height: 48,
              isLoading: _busy,
              gradientColors: [accent.primary, accent.secondary],
              onTap: _attemptUnlock,
            ),
            const SizedBox(height: 22),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: theme.isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : const Color(0xFF0F172A).withValues(alpha: 0.04),
                border: Border.all(color: theme.cardBorder),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          size: 18,
                          color: accent.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Auto-blurs every time you close or reopen',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: theme.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: accent.primary.withValues(alpha: 0.22),
                          ),
                          child: Text(
                            'ON',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: accent.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: theme.cardBorder),
                  InkWell(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(18),
                    ),
                    onTap: _disableLockForHabit,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.lock_reset_rounded,
                            size: 18,
                            color: theme.textSecondary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Disable Privacy Lock for this habit',
                              style: TextStyle(
                                fontSize: 13,
                                color: theme.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: theme.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
