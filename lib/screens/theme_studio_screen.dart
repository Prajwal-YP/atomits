import 'package:material_ui/material_ui.dart';
import '../models/app_theme.dart';
import '../state/app_controller.dart';
import '../widgets/glass_widgets.dart';

class ThemeStudioScreen extends StatefulWidget {
  const ThemeStudioScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<ThemeStudioScreen> createState() => _ThemeStudioScreenState();
}

class _ThemeStudioScreenState extends State<ThemeStudioScreen> {
  late final PageController _pageController;
  late int _activeIndex;

  @override
  void initState() {
    super.initState();
    _activeIndex = AppThemePreset.all
        .indexWhere((t) => t.id == widget.controller.themeId);
    if (_activeIndex < 0) _activeIndex = 0;
    _pageController = PageController(
      initialPage: _activeIndex,
      viewportFraction: 0.72,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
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
                        const Expanded(
                          child: Center(
                            child: Text(
                              'Theme Studio',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(22, 10, 22, 18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Appearance & Themes',
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.7,
                                    color: theme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Swipe to switch live between AMOLED, Rose Gold, Obsidian & Pearl Glass',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: theme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Interactive glossy horizontal theme carousel
                          SizedBox(
                            height: 280,
                            child: PageView.builder(
                              controller: _pageController,
                              itemCount: AppThemePreset.all.length,
                              onPageChanged: (index) {
                                setState(() => _activeIndex = index);
                                widget.controller.setTheme(
                                  AppThemePreset.all[index].id,
                                  syncDefaultAccent: true,
                                );
                              },
                              itemBuilder: (context, index) {
                                final preset = AppThemePreset.all[index];
                                final isActive = preset.id == widget.controller.themeId;
                                return AnimatedScale(
                                  duration: const Duration(milliseconds: 260),
                                  curve: Curves.easeOutCubic,
                                  scale: isActive ? 1.0 : 0.90,
                                  child: GestureDetector(
                                    onTap: () {
                                      _pageController.animateToPage(
                                        index,
                                        duration: const Duration(milliseconds: 340),
                                        curve: Curves.easeOutCubic,
                                      );
                                      widget.controller.setTheme(
                                        preset.id,
                                        syncDefaultAccent: true,
                                      );
                                    },
                                    child: _ThemePreviewCard(
                                      preset: preset,
                                      isActive: isActive,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Pager dots
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(AppThemePreset.all.length, (i) {
                              final active = i == _activeIndex;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 240),
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                height: 7,
                                width: active ? 22 : 7,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  color: active
                                      ? accent.primary
                                      : theme.textSecondary.withValues(alpha: 0.35),
                                  boxShadow: active
                                      ? [
                                          BoxShadow(
                                            color: accent.primary.withValues(alpha: 0.48),
                                            blurRadius: 8,
                                          ),
                                        ]
                                      : null,
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 24),

                          // Accent Glow Orbs
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: GlassCard(
                              theme: theme,
                              glossy: widget.controller.glossyReflectionsEnabled,
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Accent Glow',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: theme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: AccentGlow.all.map((orb) {
                                      final selected = orb.id == accent.id;
                                      return GestureDetector(
                                        onTap: () => widget.controller.setAccent(orb.id),
                                        child: Column(
                                          children: [
                                            AnimatedContainer(
                                              duration: const Duration(milliseconds: 220),
                                              width: 48,
                                              height: 48,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                gradient: RadialGradient(
                                                  center: const Alignment(-0.3, -0.35),
                                                  colors: [
                                                    Colors.white.withValues(alpha: 0.85),
                                                    orb.primary,
                                                    orb.secondary,
                                                  ],
                                                  stops: const [0.0, 0.42, 1.0],
                                                ),
                                                border: Border.all(
                                                  color: selected
                                                      ? theme.textPrimary
                                                      : Colors.transparent,
                                                  width: 2.4,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: orb.primary.withValues(
                                                      alpha: selected ? 0.58 : 0.30,
                                                    ),
                                                    blurRadius: selected ? 18 : 10,
                                                  ),
                                                ],
                                              ),
                                              child: selected
                                                  ? const Icon(
                                                      Icons.check_rounded,
                                                      color: Colors.white,
                                                      size: 22,
                                                    )
                                                  : null,
                                            ),
                                            const SizedBox(height: 7),
                                            Text(
                                              orb.name,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: selected
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: selected
                                                    ? theme.textPrimary
                                                    : theme.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Performance & Glossy Effect Toggles
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: GlassCard(
                              theme: theme,
                              glossy: widget.controller.glossyReflectionsEnabled,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              child: Column(
                                children: [
                                  _toggleRow(
                                    theme: theme,
                                    accent: accent,
                                    title: 'Smooth Glow Animations',
                                    subtitle: 'Lightweight GPU aurora drift (60/120fps)',
                                    value: widget.controller.glowAnimationsEnabled,
                                    onChanged: widget.controller.setGlowAnimations,
                                  ),
                                  Divider(height: 1, color: theme.cardBorder),
                                  _toggleRow(
                                    theme: theme,
                                    accent: accent,
                                    title: 'Glossy Card Reflections',
                                    subtitle: 'Cut-glass top sheen and subtle depth',
                                    value: widget.controller.glossyReflectionsEnabled,
                                    onChanged: widget.controller.setGlossyReflections,
                                  ),
                                ],
                              ),
                            ),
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

  Widget _toggleRow({
    required AppThemePreset theme,
    required AccentGlow accent,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            activeThumbColor: accent.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _ThemePreviewCard extends StatelessWidget {
  const _ThemePreviewCard({
    required this.preset,
    required this.isActive,
  });

  final AppThemePreset preset;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final accent = AccentGlow.byId(preset.defaultAccent);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: preset.background,
        border: Border.all(
          color: isActive ? accent.primary.withValues(alpha: 0.85) : preset.cardBorder,
          width: isActive ? 1.8 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: (isActive ? accent.primary : Colors.black)
                .withValues(alpha: isActive ? 0.36 : 0.25),
            blurRadius: isActive ? 26 : 14,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: Stack(
          children: [
            // Soft aurora wash inside preview
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.4, -0.75),
                    radius: 1.0,
                    colors: [
                      preset.auroraOne.withValues(alpha: preset.isDark ? 0.38 : 0.45),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.7, 0.7),
                    radius: 0.9,
                    colors: [
                      preset.auroraTwo.withValues(alpha: preset.isDark ? 0.24 : 0.30),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Spacer(),
                      if (isActive)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: accent.primary.withValues(alpha: 0.25),
                            border: Border.all(color: accent.primary, width: 1),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 13,
                                color: accent.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Active',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: preset.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Mini mockup habit bars
                  _miniBar(preset, preset.positiveColor, '+'),
                  const SizedBox(height: 10),
                  _miniBar(preset, preset.neutralColor, '='),
                  const SizedBox(height: 10),
                  _miniBar(preset, accent.primary, '•', blurred: true),
                  const Spacer(),
                  Text(
                    preset.name,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: preset.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    preset.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: preset.textSecondary,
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

  Widget _miniBar(
    AppThemePreset preset,
    Color color,
    String symbol, {
    bool blurred = false,
  }) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: preset.surface,
        border: Border.all(
          color: blurred ? preset.specularTop.withValues(alpha: 0.5) : preset.cardBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              color: color.withValues(alpha: 0.25),
            ),
            child: blurred
                ? Icon(Icons.lock_rounded, size: 11, color: preset.textPrimary)
                : Text(
                    symbol,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: (blurred ? preset.textSecondary : color)
                    .withValues(alpha: blurred ? 0.25 : 0.55),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
