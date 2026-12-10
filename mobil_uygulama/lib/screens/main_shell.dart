import 'dart:ui';
import 'package:flutter/material.dart';
import '../providers/app_state.dart';
import 'home_screen.dart';
import 'recognition_screen.dart';
import 'settings_screen.dart';

/// 3 sekmeli modern yüzen buzlu cam (floating pill) alt gezinme kabuğu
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
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    height: 64,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: isCameraTab
                          ? Colors.black.withValues(alpha: 0.55)
                          : p.surface.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: isCameraTab
                            ? Colors.white.withValues(alpha: 0.14)
                            : p.border.withValues(alpha: 0.8),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _navItem(
                          index: 0,
                          icon: Icons.home_outlined,
                          activeIcon: Icons.home_rounded,
                          label: 'Ana Sayfa',
                          accent: p.accent,
                          accentSoft: p.accentSoft,
                          muted: isCameraTab ? Colors.white70 : p.muted,
                        ),
                        _navItem(
                          index: 1,
                          icon: Icons.center_focus_weak_outlined,
                          activeIcon: Icons.center_focus_weak_rounded,
                          label: 'Pratik',
                          accent: p.accent,
                          accentSoft: p.accentSoft,
                          muted: isCameraTab ? Colors.white70 : p.muted,
                        ),
                        _navItem(
                          index: 2,
                          icon: Icons.settings_outlined,
                          activeIcon: Icons.settings_rounded,
                          label: 'Ayarlar',
                          accent: p.accent,
                          accentSoft: p.accentSoft,
                          muted: isCameraTab ? Colors.white70 : p.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _navItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required Color accent,
    required Color accentSoft,
    required Color muted,
  }) {
    final active = _currentIndex == index;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _goToTab(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: active ? accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                active ? activeIcon : icon,
                size: 20,
                color: active ? accent : muted,
              ),
              if (active) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
