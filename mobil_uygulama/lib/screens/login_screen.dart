import 'package:flutter/material.dart';
import '../providers/app_state.dart';
import '../widgets/app_logo.dart';
import 'main_shell.dart';

/// Kullanıcı Giriş Sayfası: Modern ambient derinlik, sade Apple & Google girişi
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleSignIn(BuildContext context, String provider) {
    AppState.instance.signInWithProvider(provider: provider);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainShell()),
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
          // Üstte yumuşak AI ambient ışık halesi
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.42),
                  radius: 0.9,
                  colors: [p.glow, Colors.transparent],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: FadeTransition(
                opacity: _fade,
                child: SlideTransition(
                  position: _slide,
                  child: Column(
                    children: [
                      const Spacer(flex: 2),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: p.surface.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: p.border),
                          boxShadow: p.cardShadow,
                        ),
                        child: AppLogo(
                          size: 76,
                          accentColor: state.accent.dark,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'TİD Asistanı',
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.7,
                          color: p.text,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: 245,
                        child: Text(
                          'Türk İşaret Dilini sade adımlarla öğren ve kamerayla pratik yap.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.5,
                            color: p.muted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 44),
                      // Apple Butonu
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _handleSignIn(context, 'Apple'),
                          icon: const Icon(Icons.apple, size: 21),
                          label: const Text(
                            'Apple ile Devam Et',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.1,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: state.isDarkMode
                                ? Colors.white
                                : const Color(0xFF111111),
                            foregroundColor: state.isDarkMode
                                ? const Color(0xFF111111)
                                : Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Google Butonu
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: p.cardShadow,
                        ),
                        child: OutlinedButton(
                          onPressed: () => _handleSignIn(context, 'Google'),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: p.surface,
                            foregroundColor: p.text,
                            side: BorderSide(color: p.border),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 20,
                                height: 20,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: p.accentSoft,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  'G',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: p.accent,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                'Google ile Devam Et',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(flex: 3),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
