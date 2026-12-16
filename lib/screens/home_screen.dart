import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../providers/workout_provider.dart';
import '../widgets/accent_palette.dart';
import '../widgets/profile_app_bar.dart';
import 'history_tab.dart';
import 'settings_tab.dart';
import 'workout_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  bool _wakeLockActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_syncWakeLock());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_syncWakeLock());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      unawaited(_syncWakeLock(forceDisable: true));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_disableWakeLockSafely());
    super.dispose();
  }

  Future<void> _disableWakeLockSafely() async {
    try {
      await WakelockPlus.disable();
    } catch (_) {
      // Ignore platform wakelock errors on unsupported targets
    }
  }

  Future<void> _syncWakeLock({bool forceDisable = false}) async {
    final shouldEnable = !forceDisable && _currentIndex == 0;
    try {
      if (shouldEnable) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
      if (mounted && _wakeLockActive != shouldEnable) {
        setState(() => _wakeLockActive = shouldEnable);
      }
    } catch (_) {
      if (mounted && _wakeLockActive) {
        setState(() => _wakeLockActive = false);
      }
    }
  }

  void _onTabSelected(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
    unawaited(_syncWakeLock());
  }

  @override
  Widget build(BuildContext context) {
    final provider = WorkoutScope.of(context);
    final palette = AccentPalette.fromTheme(provider.activeProfile.accent);

    final Widget body;
    switch (_currentIndex) {
      case 0:
        body = const WorkoutTab();
      case 1:
        body = const HistoryTab();
      default:
        body = const SettingsTab();
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ProfileAppBar(
        wakeLockActive: _wakeLockActive && _currentIndex == 0,
      ),
      body: body,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTabSelected,
          backgroundColor: AppColors.background,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: palette.primary,
          unselectedItemColor: AppColors.textMuted,
          selectedFontSize: 11.5,
          unselectedFontSize: 11.5,
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(
              icon: Icon(LucideIcons.dumbbell, size: 20),
              label: 'Treino',
            ),
            BottomNavigationBarItem(
              icon: Icon(LucideIcons.history, size: 20),
              label: 'Histórico',
            ),
            BottomNavigationBarItem(
              icon: Icon(LucideIcons.settings, size: 20),
              label: 'Ajustes',
            ),
          ],
        ),
      ),
    );
  }
}
