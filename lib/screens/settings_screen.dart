import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../models/habit.dart';
import '../state/app_controller.dart';
import '../widgets/glass_widgets.dart';
import 'theme_studio_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.onOpenTransfer,
  });

  final AppController controller;
  final VoidCallback onOpenTransfer;

  Future<void> _editProfile(BuildContext context) async {
    final current = controller.profile ?? const UserProfile(name: '');
    final nameCtrl = TextEditingController(text: current.name);
    String gender = current.gender;
    DateTime? dob = current.dateOfBirth;
    final genders = ['Male', 'Female', 'Other', 'Prefer not to say'];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final theme = controller.theme;
          final accent = controller.accent;
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: GlassCard(
              theme: theme,
              radius: 30,
              blurSigma: 22,
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
              fillOverride: theme.isDark
                  ? const Color(0xEE101621)
                  : const Color(0xF6FFFFFF),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4.5,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: theme.textSecondary.withValues(alpha: 0.35),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Edit Local Profile',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: theme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      style: TextStyle(color: theme.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Name',
                        labelStyle: TextStyle(color: theme.textSecondary),
                        filled: true,
                        fillColor: theme.isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : const Color(0xFF0F172A).withValues(alpha: 0.05),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: genders.map((g) {
                        final selected = gender == g;
                        return ChoiceChip(
                          label: Text(g),
                          selected: selected,
                          selectedColor: accent.primary.withValues(alpha: 0.25),
                          onSelected: (_) => setSheetState(() => gender = g),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.calendar_today_rounded,
                        color: accent.primary,
                      ),
                      title: Text(
                        dob != null
                            ? DateFormat('dd MMM yyyy').format(dob!)
                            : 'Add Date of Birth (Optional)',
                        style: TextStyle(color: theme.textPrimary),
                      ),
                      trailing: dob != null
                          ? IconButton(
                              icon: Icon(
                                Icons.close_rounded,
                                color: theme.textSecondary,
                              ),
                              onPressed: () => setSheetState(() => dob = null),
                            )
                          : null,
                      onTap: () async {
                        final now = DateTime.now();
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: dob ?? DateTime(now.year - 24, 5, 15),
                          firstDate: DateTime(1920, 1, 1),
                          lastDate: now,
                        );
                        if (picked != null) {
                          setSheetState(() => dob = picked);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: GlossyPillButton(
                        label: 'Save Profile',
                        icon: Icons.check_rounded,
                        gradientColors: [accent.primary, accent.secondary],
                        onTap: () async {
                          final trimmed = nameCtrl.text.trim();
                          if (trimmed.isEmpty) return;
                          await controller.updateProfile(
                            UserProfile(
                              name: trimmed,
                              gender: gender,
                              dateOfBirth: dob,
                            ),
                          );
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    nameCtrl.dispose();
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final theme = controller.theme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.isDark ? const Color(0xFF141B26) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'Clear all habits?',
          style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'This removes every habit and check-in stored on this phone. Consider exporting a backup first.',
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
              'Clear Data',
              style: TextStyle(
                color: theme.negativeColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await controller.clearAllHabitsAndLogs();
  }

  @override
  Widget build(BuildContext context) {
    final theme = controller.theme;
    final accent = controller.accent;
    final p = controller.profile;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PREFERENCES',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
                color: theme.textSecondary,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Settings',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
                color: theme.textPrimary,
              ),
            ),
            const SizedBox(height: 18),

            // Profile card
            GlassCard(
              theme: theme,
              glossy: controller.glossyReflectionsEnabled,
              onTap: () => _editProfile(context),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [accent.primary, accent.secondary],
                      ),
                    ),
                    child: Text(
                      (p?.name.isNotEmpty == true ? p!.name[0] : 'A').toUpperCase(),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p?.name.isNotEmpty == true ? p!.name : 'Local Profile',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: theme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            p?.gender ?? 'Prefer not to say',
                            if (p?.dateOfBirth != null)
                              DateFormat('dd MMM yyyy').format(p!.dateOfBirth!),
                          ].join(' • '),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: theme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.edit_outlined, color: theme.textSecondary, size: 20),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Theme Studio entry card
            GlassCard(
              theme: theme,
              glossy: controller.glossyReflectionsEnabled,
              glowColor: accent.primary,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ThemeStudioScreen(controller: controller),
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [accent.primary, accent.secondary],
                      ),
                    ),
                    child: const Icon(
                      Icons.palette_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Theme Studio',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: theme.textPrimary,
                          ),
                        ),
                        Text(
                          '${theme.name} • ${accent.name} glow',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: theme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: theme.textSecondary),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Privacy & Security controls
            GlassCard(
              theme: theme,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 4),
                    child: Text(
                      'PRIVACY & SECURITY',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: theme.textSecondary,
                      ),
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Block screenshots & recent previews',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      'Protects locked cards via Android FLAG_SECURE',
                      style: TextStyle(fontSize: 12, color: theme.textSecondary),
                    ),
                    activeThumbColor: accent.primary,
                    value: controller.flagSecureEnabled,
                    onChanged: controller.setFlagSecure,
                  ),
                  Divider(height: 1, color: theme.cardBorder),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.lock_clock_rounded,
                          size: 18,
                          color: accent.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Auto-blur is always ON for locked cards whenever you close or reopen Atomits.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: theme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Local data overview
            GlassCard(
              theme: theme,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.storage_rounded, color: accent.secondary),
                    title: Text(
                      'Local Offline Data',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: theme.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      '${controller.habits.length} habits • ${controller.lockedCount} locked • ${controller.totalCompletedLogsCount} check-ins',
                      style: TextStyle(fontSize: 12, color: theme.textSecondary),
                    ),
                    trailing: TextButton(
                      onPressed: onOpenTransfer,
                      child: Text(
                        'Backup',
                        style: TextStyle(
                          color: accent.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Divider(height: 1, color: theme.cardBorder),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.delete_sweep_outlined,
                      color: theme.negativeColor,
                    ),
                    title: Text(
                      'Clear All Habits & Logs',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.negativeColor,
                      ),
                    ),
                    onTap: () => _confirmClearAll(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Center(
              child: Text(
                'Atomits v1.0.0 • 100% Local • No Account Required',
                style: TextStyle(
                  fontSize: 12,
                  color: theme.textSecondary.withValues(alpha: 0.75),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
