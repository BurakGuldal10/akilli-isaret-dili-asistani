import 'package:flutter/material.dart';
import '../providers/app_state.dart';
import 'home_screen.dart';
import 'recognition_screen.dart';
import 'settings_screen.dart';

/// 3 sekmeli sade alt gezinme kabuğu (Ana Sayfa, Pratik, Ayarlar)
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
        final p = AppState.instance.palette;

        final pages = [
          HomeScreen(
            onOpenPractice: () => _goToTab(1),
            onOpenSettings: () => _goToTab(2),
          ),
          RecognitionScreen(isActive: _currentIndex == 1),
          const SettingsScreen(),
        ];

        return Scaffold(
          backgroundColor: p.background,
          body: IndexedStack(
            index: _currentIndex,
            children: pages,
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: p.surface,
              border: Border(top: BorderSide(color: p.border)),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 60,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _navItem(
                      index: 0,
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      label: 'Ana Sayfa',
                      accent: p.accent,
                      muted: p.muted,
                    ),
                    _navItem(
                      index: 1,
                      icon: Icons.center_focus_weak_outlined,
                      activeIcon: Icons.center_focus_weak_rounded,
                      label: 'Pratik',
                      accent: p.accent,
                      muted: p.muted,
                    ),
                    _navItem(
                      index: 2,
                      icon: Icons.settings_outlined,
                      activeIcon: Icons.settings_rounded,
                      label: 'Ayarlar',
                      accent: p.accent,
                      muted: p.muted,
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

  Widget _navItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required Color accent,
    required Color muted,
  }) {
    final active = _currentIndex == index;
    final color = active ? accent : muted;

    return Expanded(
      child: InkWell(
        onTap: () => _goToTab(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(active ? activeIcon : icon, size: 22, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
