import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'state/app_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AtomitsApp());
}

class AtomitsApp extends StatefulWidget {
  const AtomitsApp({super.key});

  @override
  State<AtomitsApp> createState() => _AtomitsAppState();
}

class _AtomitsAppState extends State<AtomitsApp> with WidgetsBindingObserver {
  final AppController _controller = AppController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller.initialize();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Auto-blur every locked habit card whenever the app is minimized, closed, or backgrounded.
    if (state == AppLifecycleState.inactive) {
      if (_controller.hasAnyUnlockedPrivateHabit) {
        _controller.setPrivacyCurtain(true);
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _controller.relockAllHabits();
      _controller.setPrivacyCurtain(false);
    } else if (state == AppLifecycleState.resumed) {
      _controller.setPrivacyCurtain(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Atomits',
          debugShowCheckedModeBanner: false,
          theme: _controller.materialTheme,
          home: Stack(
            children: [
              if (!_controller.isInitialized)
                Scaffold(
                  backgroundColor: _controller.theme.background,
                  body: const Center(child: CircularProgressIndicator()),
                )
              else if (!_controller.isOnboarded)
                OnboardingScreen(controller: _controller)
              else
                HomeShell(controller: _controller),

              // Instant frosted curtain for Android app-switcher snapshot when a private habit was open
              if (_controller.privacyCurtainActive)
                Positioned.fill(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                    child: Container(
                      color: _controller.theme.background.withValues(alpha: 0.72),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.lock_rounded,
                              size: 44,
                              color: _controller.theme.textPrimary,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Atomits',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: _controller.theme.textPrimary,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
