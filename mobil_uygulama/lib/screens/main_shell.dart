import 'package:flutter/material.dart';
import '../providers/app_state.dart';
import 'home_screen.dart';
import 'recognition_screen.dart';
import 'settings_screen.dart';

/// 2. referans görseldeki gibi ortasında büyük yuvarlak kamera aksiyon butonu bulunan 3 sekmeli alt bar
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  void _goToTab(int index) {
    if (_currentIndex != index) {
      setState(() => _currentIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final p = state.palette;

        final pages = [
          HomeScreen(
            onOpenPractice: () => _goToTab(1),
            onOpenSettings: () => _goToTab(2),
          ),
          RecognitionScreen(isActive: _currentIndex == 1),
          const SettingsScreen(),
        ];

        final isCameraTab = _currentIndex == 1;

        return Scaffold(
          backgroundColor: p.background,
          extendBody: true,
          body: IndexedStack(
            index: _currentIndex,
            children: pages,
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
              child: Container(
                height: 68,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: isCameraTab ? const Color(0xFF14161D) : p.surface,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: isCameraTab
                        ? Colors.white.withValues(alpha: 0.12)
                        : p.border,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _sideNavItem(
                      index: 0,
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      label: 'Ana Sayfa',
                      accent: p.accent,
                      muted: isCameraTab ? Colors.white60 : p.muted,
                    ),
                    // Ortadaki Büyük Yuvarlak Kamera/Pratik Butonu
                    GestureDetector(
                      onTap: () => _goToTab(1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          gradient: isCameraTab
                              ? p.primaryGradient
                              : const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF14161D),
                                    Color(0xFF2B3040),
                                  ],
                                ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: (isCameraTab
                                      ? p.accent
                                      : const Color(0xFF14161D))
                                  .withValues(alpha: 0.35),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.center_focus_strong_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                    _sideNavItem(
                      index: 2,
                      icon: Icons.settings_outlined,
                      activeIcon: Icons.settings_rounded,
                      label: 'Ayarlar',
                      accent: p.accent,
                      muted: isCameraTab ? Colors.white60 : p.muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _sideNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required Color accent,
    required Color muted,
  }) {
    final active = _currentIndex == index;
    final color = active ? accent : muted;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _goToTab(index),
      child: SizedBox(
        width: 84,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(active ? activeIcon : icon, size: 24, color: color),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
