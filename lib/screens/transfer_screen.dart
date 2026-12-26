import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/app_theme.dart';
import '../models/habit.dart';
import '../services/bluetooth_service.dart';
import '../services/transfer_service.dart';
import '../state/app_controller.dart';
import '../widgets/glass_widgets.dart';

class TransferScreen extends StatefulWidget {
  const TransferScreen({
    super.key,
    required this.controller,
    this.preselectedHabitId,
    required this.onConsumePreselected,
  });

  final AppController controller;
  final String? preselectedHabitId;
  final VoidCallback onConsumePreselected;

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  final TransferService _transfer = TransferService();
  final BluetoothTransferService _bluetooth = BluetoothTransferService();

  bool _fullBackup = true;
  bool _includeHistory = true;
  bool _includeProfile = true;
  final Set<String> _selectedIds = <String>{};
  bool _busy = false;

  @override
  void didUpdateWidget(covariant TransferScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final pre = widget.preselectedHabitId;
    if (pre != null && pre.isNotEmpty) {
      setState(() {
        _fullBackup = false;
        _selectedIds
          ..clear()
          ..add(pre);
      });
      widget.onConsumePreselected();
    }
  }

  Future<bool> _verifyLockedInclusion(List<Habit> targetHabits) async {
    final hasLocked = targetHabits.any((h) => h.privacyLockEnabled);
    if (!hasLocked) return true;
    final res = await widget.controller.verifyForAction(
      'Verify identity to include private locked habit(s) in this export',
    );
    if (!res.success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.message ?? 'Export cancelled.')),
      );
    }
    return res.success;
  }

  Future<String?> _askOptionalPassword({
    required String title,
    required String subtitle,
    required bool required,
    String? errorHint,
  }) async {
    final controller = TextEditingController();
    final theme = widget.controller.theme;
    final accent = widget.controller.accent;
    bool obscure = true;

    final result = await showDialog<String?>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: theme.isDark ? const Color(0xFF131A26) : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Text(
              title,
              style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w700),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subtitle,
                  style: TextStyle(color: theme.textSecondary, fontSize: 13),
                ),
                if (errorHint != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    errorHint,
                    style: TextStyle(
                      color: theme.negativeColor,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                TextField(
                  controller: controller,
                  obscureText: obscure,
                  autofocus: true,
                  style: TextStyle(color: theme.textPrimary),
                  decoration: InputDecoration(
                    labelText: required ? 'Password' : 'Password (optional)',
                    labelStyle: TextStyle(color: theme.textSecondary),
                    filled: true,
                    fillColor: theme.isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : const Color(0xFF0F172A).withValues(alpha: 0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                        color: theme.textSecondary,
                      ),
                      onPressed: () => setDialogState(() => obscure = !obscure),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(null),
                child: Text('Cancel', style: TextStyle(color: theme.textSecondary)),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(controller.text),
                child: Text(
                  required ? 'Unlock' : 'Continue',
                  style: TextStyle(
                    color: accent.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
    return result;
  }

  Future<String?> _prepareExportEnvelope({required bool askPassword}) async {
    final targetHabits = _fullBackup
        ? widget.controller.habits
        : widget.controller.habits
            .where((h) => _selectedIds.contains(h.id))
            .toList();

    if (targetHabits.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one habit to export.')),
      );
      return null;
    }

    final okLocked = await _verifyLockedInclusion(targetHabits);
    if (!okLocked) return null;

    String? password = '';
    if (askPassword) {
      password = await _askOptionalPassword(
        title: 'Encrypt Backup?',
        subtitle:
            'Add a password for AES-256 protection, or leave blank to export a plain Atomits file.',
        required: false,
      );
      if (password == null) return null;
    }

    final payload = await widget.controller.buildBackupPayload(
      fullBackup: _fullBackup,
      selectedHabitIds: _selectedIds,
      includeHistory: _includeHistory,
      includeProfile: _includeProfile,
    );
    return _transfer.encodeEnvelope(payload, password: password);
  }

  Future<void> _exportViaShareSheet() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final envelope = await _prepareExportEnvelope(askPassword: true);
      if (envelope == null) return;
      final prefix = _fullBackup ? 'atomits_full_backup' : 'atomits_habits';
      await _transfer.shareEnvelopeFile(
        envelopeJson: envelope,
        filePrefix: prefix,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openBluetoothTransferSheet() async {
    final theme = widget.controller.theme;
    final accent = widget.controller.accent;

    final supported = await _bluetooth.isSupported();
    if (!mounted) return;
    if (!supported) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bluetooth is not supported on this device.')),
      );
      return;
    }

    bool granted = false;
    try {
      granted = await _bluetooth.requestPermissions();
    } catch (_) {}
    if (!mounted) return;
    if (!granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Allow Nearby / Bluetooth permission to transfer directly.'),
        ),
      );
      return;
    }

    final enabled = await _bluetooth.isEnabled();
    if (!enabled) {
      try {
        final turnedOn = await _bluetooth.requestEnable();
        if (!turnedOn) return;
      } catch (_) {
        return;
      }
    }

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BluetoothSheet(
        theme: theme,
        accent: accent,
        bluetooth: _bluetooth,
        onPrepareSendPayload: () => _prepareExportEnvelope(askPassword: true),
        onReceivedRawPayload: (raw) => _handleDecodedImport(raw),
      ),
    );
  }

  Future<void> _importFromFile() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final raw = await _transfer.pickBackupFileContents();
      if (raw == null) return;
      await _handleDecodedImport(raw);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not read file: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleDecodedImport(String rawText) async {
    var result = await _transfer.decodeEnvelope(rawText);
    while (result.needsPassword && mounted) {
      final pwd = await _askOptionalPassword(
        title: 'Encrypted Backup',
        subtitle: 'Enter the password used when this backup was created.',
        required: true,
        errorHint: result.errorMessage,
      );
      if (pwd == null) return;
      result = await _transfer.decodeEnvelope(rawText, password: pwd);
    }

    if (!mounted) return;
    final payload = result.payload;
    if (payload == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.errorMessage ?? 'Invalid backup file.')),
      );
      return;
    }

    await _showImportPreview(payload);
  }

  Future<void> _showImportPreview(BackupPayload payload) async {
    final theme = widget.controller.theme;
    final accent = widget.controller.accent;
    ImportConflictMode mode = ImportConflictMode.merge;
    bool importProfile = payload.profile != null;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => GlassCard(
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
                const SizedBox(height: 18),
                Text(
                  'Import Preview',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Found ${payload.habits.length} habit(s) and ${payload.logs.length} check-in log(s).',
                  style: TextStyle(color: theme.textSecondary, fontSize: 14),
                ),
                const SizedBox(height: 16),
                _modeTile(
                  theme,
                  accent,
                  selected: mode == ImportConflictMode.merge,
                  title: 'Merge (Recommended)',
                  subtitle: 'Adds new habits and updates matching ones',
                  onTap: () => setSheetState(() => mode = ImportConflictMode.merge),
                ),
                const SizedBox(height: 8),
                _modeTile(
                  theme,
                  accent,
                  selected: mode == ImportConflictMode.skipDuplicates,
                  title: 'Skip Duplicates',
                  subtitle: 'Keeps existing habits untouched, adds only new',
                  onTap: () =>
                      setSheetState(() => mode = ImportConflictMode.skipDuplicates),
                ),
                const SizedBox(height: 8),
                _modeTile(
                  theme,
                  accent,
                  selected: mode == ImportConflictMode.replaceAll,
                  title: 'Replace All Data',
                  subtitle: 'Replaces current scorecard with this backup',
                  onTap: () =>
                      setSheetState(() => mode = ImportConflictMode.replaceAll),
                ),
                if (payload.profile != null) ...[
                  const SizedBox(height: 12),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Import profile (${payload.profile!.name})',
                      style: TextStyle(
                        color: theme.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    activeThumbColor: accent.primary,
                    value: importProfile,
                    onChanged: (v) => setSheetState(() => importProfile = v),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: GlossyPillButton(
                    label: 'Import Now',
                    icon: Icons.download_done_rounded,
                    gradientColors: [accent.primary, accent.secondary],
                    onTap: () async {
                      await widget.controller.importBackup(
                        payload,
                        mode,
                        importProfile: importProfile,
                      );
                      if (!ctx.mounted) return;
                      Navigator.of(ctx).pop();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Imported ${payload.habits.length} habit(s) successfully.',
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeTile(
    AppThemePreset theme,
    AccentGlow accent, {
    required bool selected,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          color: selected
              ? accent.primary.withValues(alpha: 0.16)
              : (theme.isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : const Color(0xFF0F172A).withValues(alpha: 0.04)),
          border: Border.all(
            color: selected ? accent.primary : theme.cardBorder,
            width: selected ? 1.3 : 0.8,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? accent.primary : theme.textSecondary,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: theme.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: theme.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.controller.theme;
    final accent = widget.controller.accent;
    final habits = widget.controller.habits;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TRANSFER & BACKUP',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
                color: theme.textSecondary,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Move Your Habits',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
                color: theme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Export one habit or everything to another phone — offline or encrypted.',
              style: TextStyle(fontSize: 13.5, color: theme.textSecondary),
            ),
            const SizedBox(height: 20),

            // Scope toggle pill
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: theme.isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : const Color(0xFF0F172A).withValues(alpha: 0.05),
                border: Border.all(color: theme.cardBorder),
              ),
              child: Row(
                children: [
                  _scopeTab('Full Backup', _fullBackup, () {
                    setState(() => _fullBackup = true);
                  }),
                  _scopeTab('Selected Habits', !_fullBackup, () {
                    setState(() => _fullBackup = false);
                  }),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Options & Selectable habits list
            if (!_fullBackup) ...[
              GlassCard(
                theme: theme,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: habits.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'No habits yet to export.',
                          style: TextStyle(color: theme.textSecondary),
                        ),
                      )
                    : Column(
                        children: habits.map((habit) {
                          final selected = _selectedIds.contains(habit.id);
                          final blurred = widget.controller.isHabitBlurred(habit);
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              setState(() {
                                if (selected) {
                                  _selectedIds.remove(habit.id);
                                } else {
                                  _selectedIds.add(habit.id);
                                }
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              child: Row(
                                children: [
                                  Icon(
                                    selected
                                        ? Icons.check_circle_rounded
                                        : Icons.circle_outlined,
                                    color: selected
                                        ? accent.primary
                                        : theme.textSecondary,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 12),
                                  if (habit.privacyLockEnabled) ...[
                                    Icon(
                                      Icons.lock_rounded,
                                      size: 16,
                                      color: theme.textSecondary,
                                    ),
                                    const SizedBox(width: 6),
                                  ] else ...[
                                    Text(
                                      habit.emoji,
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  Expanded(
                                    child: Text(
                                      blurred
                                          ? 'Private Habit • Lock Required'
                                          : '${habit.title} (${habit.sign.symbol})',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w500,
                                        color: theme.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
              ),
              const SizedBox(height: 12),
            ],

            GlassCard(
              theme: theme,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Include daily check-in history',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.textPrimary,
                      ),
                    ),
                    activeThumbColor: accent.primary,
                    value: _includeHistory,
                    onChanged: (v) => setState(() => _includeHistory = v),
                  ),
                  if (_fullBackup) ...[
                    Divider(height: 1, color: theme.cardBorder),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Include local profile (Name, DOB)',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: theme.textPrimary,
                        ),
                      ),
                      activeThumbColor: accent.primary,
                      value: _includeProfile,
                      onChanged: (v) => setState(() => _includeProfile = v),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),

            Text(
              'Send via',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: theme.textSecondary,
              ),
            ),
            const SizedBox(height: 10),

            // Encrypted File Share Card
            GlassCard(
              theme: theme,
              glossy: widget.controller.glossyReflectionsEnabled,
              glowColor: theme.positiveColor,
              onTap: _exportViaShareSheet,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.positiveColor.withValues(alpha: 0.20),
                      border: Border.all(
                        color: theme.positiveColor.withValues(alpha: 0.65),
                      ),
                    ),
                    child: Icon(
                      Icons.shield_rounded,
                      color: theme.positiveColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Encrypted File Share',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: theme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Quick Share, WhatsApp, or Files (AES-256)',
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
            const SizedBox(height: 12),

            // Direct Bluetooth Transfer Card
            GlassCard(
              theme: theme,
              glossy: widget.controller.glossyReflectionsEnabled,
              glowColor: theme.neutralColor,
              onTap: _openBluetoothTransferSheet,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.neutralColor.withValues(alpha: 0.20),
                      border: Border.all(
                        color: theme.neutralColor.withValues(alpha: 0.65),
                      ),
                    ),
                    child: Icon(
                      Icons.bluetooth_connected_rounded,
                      color: theme.neutralColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Direct Bluetooth Transfer',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: theme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Send or receive with a paired Android phone',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: theme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: theme.neutralColor.withValues(alpha: 0.16),
                      border: Border.all(
                        color: theme.neutralColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      'Offline',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: theme.neutralColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Import Backup Button
            SizedBox(
              width: double.infinity,
              height: 54,
              child: GlassCard(
                theme: theme,
                radius: 27,
                padding: EdgeInsets.zero,
                onTap: _importFromFile,
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.file_upload_outlined,
                        color: theme.textPrimary,
                        size: 20,
                      ),
                      const SizedBox(width: 9),
                      Text(
                        'Import Backup or Habit File',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: theme.textPrimary,
                        ),
                      ),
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

  Widget _scopeTab(String label, bool active, VoidCallback onTap) {
    final theme = widget.controller.theme;
    final accent = widget.controller.accent;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 11),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: active
                ? accent.primary.withValues(alpha: theme.isDark ? 0.25 : 0.16)
                : Colors.transparent,
            border: active
                ? Border.all(color: accent.primary.withValues(alpha: 0.72))
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? theme.textPrimary : theme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _BluetoothSheet extends StatefulWidget {
  const _BluetoothSheet({
    required this.theme,
    required this.accent,
    required this.bluetooth,
    required this.onPrepareSendPayload,
    required this.onReceivedRawPayload,
  });

  final AppThemePreset theme;
  final AccentGlow accent;
  final BluetoothTransferService bluetooth;
  final Future<String?> Function() onPrepareSendPayload;
  final Future<void> Function(String raw) onReceivedRawPayload;

  @override
  State<_BluetoothSheet> createState() => _BluetoothSheetState();
}

class _BluetoothSheetState extends State<_BluetoothSheet> {
  List<BluetoothPeer> _peers = [];
  bool _loading = true;
  bool _sending = false;
  bool _receiving = false;
  String? _status;

  @override
  void initState() {
    super.initState();
    _loadPeers();
  }

  @override
  void dispose() {
    if (_receiving) {
      widget.bluetooth.stopReceiving();
    }
    super.dispose();
  }

  Future<void> _loadPeers() async {
    setState(() {
      _loading = true;
      _status = null;
    });
    try {
      final list = await widget.bluetooth.getPairedDevices();
      if (mounted) setState(() => _peers = list);
    } on PlatformException catch (e) {
      if (mounted) setState(() => _status = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendTo(BluetoothPeer peer) async {
    setState(() {
      _sending = true;
      _status = 'Preparing backup…';
    });
    final payload = await widget.onPrepareSendPayload();
    if (payload == null) {
      if (mounted) {
        setState(() {
          _sending = false;
          _status = null;
        });
      }
      return;
    }
    if (mounted) setState(() => _status = 'Sending to ${peer.name}…');
    try {
      await widget.bluetooth.sendPayload(
        address: peer.address,
        payload: payload,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sent successfully to ${peer.name}.')),
      );
    } on PlatformException catch (e) {
      if (mounted) setState(() => _status = e.message ?? 'Bluetooth send failed.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _startReceiving() async {
    setState(() {
      _receiving = true;
      _status = 'Waiting for sender on Atomits (90s)…';
    });
    try {
      final raw = await widget.bluetooth.startReceiving();
      if (!mounted) return;
      Navigator.of(context).pop();
      await widget.onReceivedRawPayload(raw);
    } on PlatformException catch (e) {
      if (mounted) {
        setState(() {
          _receiving = false;
          _status = e.message ?? 'Receive cancelled.';
        });
      }
    }
  }

  Future<void> _stopReceiving() async {
    await widget.bluetooth.stopReceiving();
    if (mounted) {
      setState(() {
        _receiving = false;
        _status = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final accent = widget.accent;

    return GlassCard(
      theme: theme,
      radius: 30,
      blurSigma: 24,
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
            const SizedBox(height: 18),
            Row(
              children: [
                Icon(Icons.bluetooth_rounded, color: theme.neutralColor, size: 24),
                const SizedBox(width: 8),
                Text(
                  'Direct Bluetooth',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: _sending || _receiving ? null : _loadPeers,
                  icon: Icon(Icons.refresh_rounded, color: theme.textSecondary),
                ),
              ],
            ),
            Text(
              'Pair both Android phones in system Bluetooth settings first. Receiver taps "Receive", then sender taps the phone name.',
              style: TextStyle(fontSize: 12.5, color: theme.textSecondary),
            ),
            if (_status != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: theme.neutralColor.withValues(alpha: 0.14),
                ),
                child: Row(
                  children: [
                    if (_sending || _receiving) ...[
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Text(
                        _status!,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: theme.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: GlossyPillButton(
                label: _receiving ? 'Cancel Receiving' : 'Receive Incoming Habits',
                icon: _receiving ? Icons.close_rounded : Icons.download_rounded,
                height: 48,
                gradientColors: _receiving
                    ? [theme.negativeColor, const Color(0xFFBE123C)]
                    : [theme.neutralColor, accent.secondary],
                onTap: _sending
                    ? null
                    : (_receiving ? _stopReceiving : _startReceiving),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Paired Phones (Tap to Send)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: theme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(18),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_peers.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'No paired Bluetooth devices found. Pair the other phone in Android Settings → Bluetooth first.',
                  style: TextStyle(fontSize: 13, color: theme.textSecondary),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _peers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final peer = _peers[idx];
                    return GlassCard(
                      theme: theme,
                      radius: 14,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      onTap: (_sending || _receiving) ? null : () => _sendTo(peer),
                      child: Row(
                        children: [
                          Icon(
                            Icons.smartphone_rounded,
                            color: theme.neutralColor,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  peer.name,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: theme.textPrimary,
                                  ),
                                ),
                                Text(
                                  peer.address,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: theme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.send_rounded, color: accent.primary, size: 18),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
