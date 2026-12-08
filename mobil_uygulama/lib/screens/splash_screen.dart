import 'package:flutter/material.dart';
import '../providers/app_state.dart';
import '../widgets/app_logo.dart';
import 'login_screen.dart';
import 'main_shell.dart';

/// Açılış Ekranı (Splash 3): Birleşik logo + kısa slogan
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1400), _navigateNext);
  }

  void _navigateNext() {
    if (!mounted) return;
    final destination = AppState.instance.isLoggedIn
        ? const MainShell()
        : const LoginScreen();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppState.instance.palette;

    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppLogo(
                      size: 84,
                      accentColor: AppState.instance.accent.dark,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'TİD Asistanı',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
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
            Padding(
              padding: const EdgeInsets.only(bottom: 36),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _dot(p.accent, active: true),
                  const SizedBox(width: 6),
                  _dot(p.accent, active: false),
                  const SizedBox(width: 6),
                  _dot(p.accent, active: false),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dot(Color color, {required bool active}) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        color: active ? color : color.withValues(alpha: 0.28),
        shape: BoxShape.circle,
      ),
    );
  }
}
