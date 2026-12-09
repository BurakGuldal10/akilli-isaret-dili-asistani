import 'package:flutter/material.dart';
import '../providers/app_state.dart';
import '../widgets/app_logo.dart';
import 'main_shell.dart';

/// Kullanıcı Giriş Sayfası: Yalnızca Birleşik Logo + Apple & Google giriş seçenekleri
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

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
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const Spacer(flex: 2),
              AppLogo(
                size: 80,
                accentColor: state.accent.dark,
              ),
              const SizedBox(height: 18),
              Text(
                'TİD Asistanı',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: 230,
                child: Text(
                  'Türk İşaret Dilini sade adımlarla öğren ve kamerayla pratik yap.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: p.muted,
                  ),
                ),
              ),
              const SizedBox(height: 44),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _handleSignIn(context, 'Apple'),
                  icon: const Icon(Icons.apple, size: 20),
                  label: const Text(
                    'Apple ile Devam Et',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: const Color(0xFF111111),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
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
                    backgroundColor: p.surface,
                    foregroundColor: p.text,
                    side: BorderSide(color: p.border),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 18,
                        height: 18,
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
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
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
    );
  }
}
