import 'package:material_ui/material_ui.dart';
import '../models/habit.dart';
import '../state/app_controller.dart';
import 'glass_widgets.dart';

class HabitEditorSheet extends StatefulWidget {
  const HabitEditorSheet({
    super.key,
    required this.controller,
    this.existing,
  });

  final AppController controller;
  final Habit? existing;

  static Future<void> show(
    BuildContext context,
    AppController controller, {
    Habit? existing,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => HabitEditorSheet(
        controller: controller,
        existing: existing,
      ),
    );
  }

  @override
  State<HabitEditorSheet> createState() => _HabitEditorSheetState();
}

class _HabitEditorSheetState extends State<HabitEditorSheet> {
  static const List<String> _emojis = [
    '🚶', '📖', '🧘', '💧', '🏋️', '😴',
    '✍️', '🧠', '☕', '📱', '🍎', '🎧',
    '🌿', '💰', '🎯', '🧹', '⏰', '✨',
  ];

  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  late String _emoji;
  late HabitSign _sign;
  late bool _privacyLock;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleController = TextEditingController(text: e?.title ?? '');
    _noteController = TextEditingController(text: e?.note ?? '');
    _emoji = e?.emoji ?? '✨';
    _sign = e?.sign ?? HabitSign.positive;
    _privacyLock = e?.privacyLockEnabled ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _onTogglePrivacy(bool desired) async {
    final existing = widget.existing;
    // If editing a habit whose privacy lock is currently ON, require fingerprint/device lock to turn OFF!
    if (existing != null && existing.privacyLockEnabled && !desired) {
      final result = await widget.controller.verifyForAction(
        'Confirm identity to turn off Privacy Lock for "${existing.title}"',
      );
      if (!mounted) return;
      if (!result.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message ?? 'Lock remains enabled.')),
        );
        return;
      }
    }
    setState(() => _privacyLock = desired);
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a habit name.')),
      );
      return;
    }

    setState(() => _saving = true);
    if (widget.existing == null) {
      await widget.controller.addHabit(
        title: title,
        emoji: _emoji,
        sign: _sign,
        note: _noteController.text.trim(),
        privacyLockEnabled: _privacyLock,
      );
    } else {
      await widget.controller.updateHabit(
        widget.existing!.copyWith(
          title: title,
          emoji: _emoji,
          sign: _sign,
          note: _noteController.text.trim(),
          privacyLockEnabled: _privacyLock,
        ),
      );
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.controller.theme;
    final accent = widget.controller.accent;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: GlassCard(
        theme: theme,
        radius: 30,
        blurSigma: 20,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        fillOverride: theme.isDark
            ? const Color(0xEC10151F)
            : const Color(0xF6FFFFFF),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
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
                Row(
                  children: [
                    Text(
                      widget.existing == null ? 'New Habit' : 'Edit Habit',
                      style: theme.buildThemeData(accent).textTheme.headlineSmall,
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.close_rounded, color: theme.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _titleController,
                  autofocus: widget.existing == null,
                  textCapitalization: TextCapitalization.sentences,
                  style: TextStyle(color: theme.textPrimary, fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'Habit name',
                    hintText: 'e.g., Morning Walk, Read 20 Pages',
                    hintStyle: TextStyle(color: theme.textSecondary.withValues(alpha: 0.6)),
                    labelStyle: TextStyle(color: theme.textSecondary),
                    filled: true,
                    fillColor: theme.isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : const Color(0xFF0F172A).withValues(alpha: 0.045),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: theme.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: theme.cardBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: accent.primary, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Scorecard sign',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                SignSegmentedControl(
                  value: _sign,
                  theme: theme,
                  compact: false,
                  onChanged: (s) => setState(() => _sign = s),
                ),
                const SizedBox(height: 16),
                Text(
                  'Icon',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 46,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _emojis.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final emoji = _emojis[index];
                      final selected = emoji == _emoji;
                      return GestureDetector(
                        onTap: () => setState(() => _emoji = emoji),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 46,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: selected
                                ? accent.primary.withValues(alpha: 0.24)
                                : (theme.isDark
                                    ? Colors.white.withValues(alpha: 0.06)
                                    : const Color(0xFF0F172A).withValues(alpha: 0.05)),
                            border: Border.all(
                              color: selected ? accent.primary : theme.cardBorder,
                              width: selected ? 1.4 : 0.8,
                            ),
                          ),
                          child: Text(emoji, style: const TextStyle(fontSize: 21)),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _noteController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 2,
                  style: TextStyle(color: theme.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    labelText: 'Short note (optional)',
                    hintText: 'Why this habit matters to you',
                    hintStyle: TextStyle(color: theme.textSecondary.withValues(alpha: 0.6)),
                    labelStyle: TextStyle(color: theme.textSecondary),
                    filled: true,
                    fillColor: theme.isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : const Color(0xFF0F172A).withValues(alpha: 0.045),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: theme.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: theme.cardBorder),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: theme.isDark
                        ? Colors.white.withValues(alpha: 0.05)
                        : const Color(0xFF0F172A).withValues(alpha: 0.04),
                    border: Border.all(color: theme.cardBorder),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _privacyLock ? Icons.lock_rounded : Icons.lock_open_rounded,
                        size: 20,
                        color: _privacyLock ? accent.primary : theme.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Privacy Blur Lock',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: theme.textPrimary,
                              ),
                            ),
                            Text(
                              'Auto-blurs every time you close or reopen the app',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: theme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: _privacyLock,
                        activeThumbColor: accent.primary,
                        onChanged: _onTogglePrivacy,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: GlossyPillButton(
                    label: widget.existing == null ? 'Add to Scorecard' : 'Save Changes',
                    icon: widget.existing == null ? Icons.add_rounded : Icons.check_rounded,
                    gradientColors: [accent.primary, accent.secondary],
                    isLoading: _saving,
                    onTap: _save,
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
