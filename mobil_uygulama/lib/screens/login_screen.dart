import 'package:flutter/material.dart';
import '../providers/app_state.dart';
import '../widgets/app_logo.dart';
import 'main_shell.dart';

/// Kullanıcı Giriş Sayfası: Üst Hero Canvas + Alttan Yükselen Modern Giriş Paneli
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
      duration: const Duration(milliseconds: 600),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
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
      backgroundColor: const Color(0xFF101614),
      body: Column(
        children: [
          // Üst Koyu AI Hero Sahnesi
          Expanded(
            flex: 5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        state.accent.light,
                        Color.lerp(state.accent.light, state.accent.lightSecondary, 0.55) ??
                            state.accent.lightSecondary,
                        const Color(0xFF0F1326),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: FadeTransition(
                    opacity: _fade,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Eğlenceli yüzen TİD harf rozetleri
                        Positioned(
                          top: 28,
                          left: 28,
                          child: _floatingBadge(
                            'A',
                            const Color(0xFFC4F5B8),
                            -0.14,
                          ),
                        ),
                        Positioned(
                          top: 42,
                          right: 30,
                          child: _floatingBadge(
                            'C',
                            const Color(0xFFFFD8A8),
                            0.12,
                          ),
                        ),
                        Positioned(
                          bottom: 26,
                          left: 42,
                          child: _floatingBadge(
                            'L',
                            const Color(0xFFDFD5FF),
                            0.10,
                          ),
                        ),
                        Positioned(
                          bottom: 30,
                          right: 38,
                          child: _floatingBadge(
                            'V',
                            const Color(0xFFFFC8DD),
                            -0.12,
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: state.accent.dark,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                'Yapay Zekâ Destekli TİD',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        AppLogo(
                          size: 92,
                          accentColor: state.accent.dark,
                          backgroundColor: const Color(0xFF1A2420),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'TİD Asistanı',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Alt Beyaz/Yüzey Giriş Paneli
          SlideTransition(
            position: _slide,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                26,
                28,
                26,
                28 + MediaQuery.of(context).padding.bottom,
              ),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(34),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hoş Geldiniz',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: p.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '23 harflik Türk İşaret Dili alfabesini görerek öğrenin ve kameranızla anında pratik yapın.',
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: p.muted,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _handleSignIn(context, 'Apple'),
                      icon: const Icon(Icons.apple, size: 22),
                      label: const Text(
                        'Apple ile Devam Et',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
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
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => _handleSignIn(context, 'Google'),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: p.background,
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
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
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
        ],
      ),
    );
  }

  Widget _floatingBadge(String ch, Color bg, double angle) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          ch,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Color(0xFF14161D),
          ),
        ),
      ),
    );
  }
}
