import 'package:flutter/material.dart';
import '../providers/app_state.dart';
import '../widgets/app_logo.dart';
import 'login_screen.dart';
import 'main_shell.dart';

/// Açılış Ekranı (Splash): Modern ambient ışıltılı ve zarif giriş animasyonlu açılış
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _scaleAnim = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward();
    Future.delayed(const Duration(milliseconds: 1500), _navigateNext);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _navigateNext() {
    if (!mounted) return;
    final destination = AppState.instance.isLoggedIn
        ? const MainShell()
        : const LoginScreen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, __, ___) => destination,
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    final p = state.palette;

    return Scaffold(
      backgroundColor: p.background,
      body: Stack(
        children: [
          // Yumuşak ambient arka plan ışıltısı
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.15),
                  radius: 0.85,
                  colors: [p.glow, Colors.transparent],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: FadeTransition(
                      opacity: _fadeAnim,
                      child: ScaleTransition(
                        scale: _scaleAnim,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: p.surface.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(32),
                                border: Border.all(
                                  color: p.border.withValues(alpha: 0.7),
                                ),
                                boxShadow: p.cardShadow,
                              ),
                              child: AppLogo(
                                size: 80,
                                accentColor: state.accent.dark,
                              ),
                            ),
                            const SizedBox(height: 22),
                            Text(
                              'TİD Asistanı',
                              style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.6,
                                color: p.text,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'İşaret dilini sade adımlarla öğren',
                              style: TextStyle(
                                fontSize: 13,
                                color: p.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 40),
                  child: SizedBox(
                    width: 48,
                    child: LinearProgressIndicator(
                      minHeight: 3,
                      borderRadius: BorderRadius.circular(99),
                      backgroundColor: p.surfaceAlt,
                      valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
