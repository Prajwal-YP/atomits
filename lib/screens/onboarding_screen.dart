import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../models/app_theme.dart';
import '../models/habit.dart';
import '../state/app_controller.dart';
import '../widgets/glass_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  final TextEditingController _nameController = TextEditingController();

  static const _genders = ['Male', 'Female', 'Other', 'Skip'];
  int _page = 0;
  String _selectedGender = 'Skip';
  DateTime? _dob;
  bool _saving = false;

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 24, 5, 15),
      firstDate: DateTime(1920, 1, 1),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _dob = picked);
    }
  }

  Future<void> _finish() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name to get started.')),
      );
      return;
    }
    setState(() => _saving = true);
    await widget.controller.completeOnboarding(
      UserProfile(
        name: name,
        gender: _selectedGender == 'Skip' ? 'Prefer not to say' : _selectedGender,
        dateOfBirth: _dob,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.controller.theme;
    final accent = widget.controller.accent;

    return Scaffold(
      backgroundColor: theme.background,
      body: AuroraBackground(
        theme: theme,
        accent: accent,
        animate: widget.controller.glowAnimationsEnabled,
        child: SafeArea(
          child: Column(
            children: [
              // Sleek 2-segment progress indicator
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 10),
                child: Row(
                  children: List.generate(2, (index) {
                    final active = index <= _page;
                    return Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        height: 4.5,
                        margin: EdgeInsets.only(right: index == 0 ? 10 : 0),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          gradient: active
                              ? LinearGradient(colors: [accent.primary, accent.secondary])
                              : null,
                          color: active
                              ? null
                              : (theme.isDark
                                  ? Colors.white.withValues(alpha: 0.14)
                                  : const Color(0xFF0F172A).withValues(alpha: 0.12)),
                          boxShadow: active
                              ? [
                                  BoxShadow(
                                    color: accent.primary.withValues(alpha: 0.4),
                                    blurRadius: 10,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    );
                  }),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    _buildIntroPage(theme, accent),
                    _buildProfilePage(theme, accent),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIntroPage(AppThemePreset theme, AccentGlow accent) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      child: Column(
        children: [
          const Spacer(),
          // Minimal glossy brand mark
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent.primary.withValues(alpha: 0.30),
                  accent.secondary.withValues(alpha: 0.15),
                ],
              ),
              border: Border.all(
                color: theme.specularTop.withValues(alpha: 0.55),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.primary.withValues(alpha: 0.32),
                  blurRadius: 28,
                ),
              ],
            ),
            child: Center(
              child: Text(
                '+',
                style: TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w700,
                  color: theme.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 26),
          Text(
            'Atomits',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.1,
              color: theme.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Your quiet, offline Habits Scorecard.\nSpot what builds you up, 1% at a time.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              height: 1.45,
              color: theme.textSecondary,
            ),
          ),
          const SizedBox(height: 30),
          GlassCard(
            theme: theme,
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                _introRow(
                  theme,
                  badge: '+',
                  badgeColor: theme.positiveColor,
                  title: 'Track good habits',
                  subtitle: 'Log daily wins and watch streaks grow',
                ),
                const SizedBox(height: 14),
                _introRow(
                  theme,
                  badge: '=',
                  badgeColor: theme.neutralColor,
                  title: 'Notice neutral routines',
                  subtitle: 'Bring awareness to everyday autopilot',
                ),
                const SizedBox(height: 14),
                _introRow(
                  theme,
                  badge: '-',
                  badgeColor: theme.negativeColor,
                  title: 'Flag habits to reduce',
                  subtitle: 'Lock sensitive cards behind fingerprint blur',
                ),
              ],
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: GlossyPillButton(
              label: 'Continue →',
              gradientColors: [accent.primary, accent.secondary],
              onTap: () => _pageController.animateToPage(
                1,
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _introRow(
    AppThemePreset theme, {
    required String badge,
    required Color badgeColor,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: badgeColor.withValues(alpha: 0.22),
            border: Border.all(color: badgeColor.withValues(alpha: 0.55)),
          ),
          child: Text(
            badge,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: badgeColor,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: theme.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12.5,
                  color: theme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProfilePage(AppThemePreset theme, AccentGlow accent) {
    final dobText = _dob != null ? DateFormat('dd MMM yyyy').format(_dob!) : 'Select date';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      child: Column(
        children: [
          const SizedBox(height: 18),
          Text(
            'Make it yours',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.9,
              color: theme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Everything stays private on your phone.\nNo login needed.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5,
              height: 1.45,
              color: theme.textSecondary,
            ),
          ),
          const SizedBox(height: 28),
          GlassCard(
            theme: theme,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Name',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  style: TextStyle(
                    color: theme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter your name',
                    hintStyle: TextStyle(color: theme.textSecondary.withValues(alpha: 0.55)),
                    filled: true,
                    fillColor: theme.isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : const Color(0xFF0F172A).withValues(alpha: 0.045),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: theme.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: theme.cardBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: accent.primary, width: 1.6),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Gender',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _genders.map((g) {
                    final selected = _selectedGender == g;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedGender = g),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: selected
                              ? accent.primary.withValues(alpha: 0.24)
                              : (theme.isDark
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : const Color(0xFF0F172A).withValues(alpha: 0.045)),
                          border: Border.all(
                            color: selected ? accent.primary : theme.cardBorder,
                            width: selected ? 1.3 : 0.9,
                          ),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: accent.primary.withValues(alpha: 0.28),
                                    blurRadius: 12,
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          g,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: selected ? theme.textPrimary : theme.textSecondary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Text(
                      'Date of Birth',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '(Optional)',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.textSecondary.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _pickDob,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: theme.isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : const Color(0xFF0F172A).withValues(alpha: 0.045),
                      border: Border.all(color: theme.cardBorder),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 18,
                          color: _dob != null ? accent.primary : theme.textSecondary,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          dobText,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: _dob != null
                                ? theme.textPrimary
                                : theme.textSecondary.withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: theme.isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : const Color(0xFF0F172A).withValues(alpha: 0.045),
              border: Border.all(color: theme.cardBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shield_outlined, size: 15, color: accent.primary),
                const SizedBox(width: 7),
                Text(
                  '100% Local • Offline Storage',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: theme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: GlossyPillButton(
              label: 'Start My Scorecard →',
              gradientColors: [accent.primary, accent.secondary],
              isLoading: _saving,
              onTap: _finish,
            ),
          ),
        ],
      ),
    );
  }
}
