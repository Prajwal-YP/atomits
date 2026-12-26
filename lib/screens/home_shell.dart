import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../models/habit.dart';
import '../state/app_controller.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/habit_editor_sheet.dart';
import 'habit_sheet_screen.dart';
import 'settings_screen.dart';
import 'transfer_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});
  final AppController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  String? _preselectedExportHabitId;

  void _openExportForHabit(Habit habit) {
    setState(() {
      _preselectedExportHabitId = habit.id;
      _tabIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final theme = controller.theme;
    final accent = controller.accent;

    // Subtle adaptive aurora tint when filtering +, =, or - on the Sheet tab
    Color? tintOverride;
    if (_tabIndex == 0) {
      tintOverride = switch (controller.activeFilter) {
        '+' => theme.positiveColor,
        '=' => theme.neutralColor,
        '-' => theme.negativeColor,
        _ => null,
      };
    }

    return Scaffold(
      backgroundColor: theme.background,
      body: AuroraBackground(
        theme: theme,
        accent: accent,
        animate: controller.glowAnimationsEnabled,
        tintOverride: tintOverride,
        child: Stack(
          children: [
            IndexedStack(
              index: _tabIndex,
              children: [
                HabitSheetScreen(
                  controller: controller,
                  onExportHabit: _openExportForHabit,
                ),
                TransferScreen(
                  controller: controller,
                  preselectedHabitId: _preselectedExportHabitId,
                  onConsumePreselected: () => _preselectedExportHabitId = null,
                ),
                SettingsScreen(
                  controller: controller,
                  onOpenTransfer: () => setState(() => _tabIndex = 1),
                ),
              ],
            ),

            // Floating translucent glass bottom navigation pill
            Positioned(
              left: 0,
              right: 0,
              bottom: 18,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(30),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                            child: Container(
                              height: 62,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(30),
                                color: theme.isDark
                                    ? const Color(0xCC111722)
                                    : const Color(0xEBFFFFFF),
                                border: Border.all(
                                  color: theme.specularTop.withValues(alpha: 0.45),
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: theme.isDark ? 0.36 : 0.12,
                                    ),
                                    blurRadius: 24,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  _navItem(0, Icons.assignment_outlined, 'Sheet'),
                                  _navItem(1, Icons.swap_horiz_rounded, 'Transfer'),
                                  _navItem(2, Icons.settings_outlined, 'Settings'),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (_tabIndex == 0) ...[
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: () => HabitEditorSheet.show(context, controller),
                          child: Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [accent.primary, accent.secondary],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.45),
                                width: 1.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: accent.primary.withValues(alpha: 0.48),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.add_rounded,
                              color: Colors.white,
                              size: 29,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label) {
    final theme = widget.controller.theme;
    final accent = widget.controller.accent;
    final active = _tabIndex == index;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _tabIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          margin: const EdgeInsets.symmetric(vertical: 7, horizontal: 3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: active
                ? accent.primary.withValues(alpha: theme.isDark ? 0.22 : 0.14)
                : Colors.transparent,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 22,
                color: active ? accent.primary : theme.textSecondary,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? accent.primary : theme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
