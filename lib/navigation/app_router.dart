import 'package:flutter/material.dart';

import '../services/platform_bridge.dart';
import '../state/app_state.dart';
import '../screens/onboarding_screen.dart';
import '../screens/main_scaffold_screen.dart';
import '../screens/pause_screen.dart';

/// Determines the initial route and handles mid-session navigation
/// when the AccessibilityService pushes a new blocked app.
class AppRouter {
  final PlatformBridge _bridge;
  final AppState _appState;

  AppRouter({
    required PlatformBridge bridge,
    required AppState appState,
  })  : _bridge = bridge,
        _appState = appState;

  /// Determines the initial screen based on launch source.
  ///
  /// Called once during app startup with retry logic for cold starts.
  Future<Widget> getInitialScreen() async {
    // 1. Check onboarding
    if (!_appState.isOnboardingCompleted) {
      return const OnboardingScreen();
    }

    // 2. Check if launched from AccessibilityService
    final blockedApp = await _bridge.getBlockedApp();
    if (blockedApp != null && blockedApp.isNotEmpty) {
      return PauseScreen(blockedAppPackage: blockedApp);
    }

    // 3. Manual launch → dashboard (now the main scaffold with tabs)
    return const MainScaffoldScreen();
  }

  /// Sets up listeners for native events (blocked app, manual launch).
  void setupMethodChannelListeners(GlobalKey<NavigatorState> navigatorKey) {
    _bridge.methodChannel.setMethodCallHandler((call) async {
      final navigator = navigatorKey.currentState;
      if (navigator == null) return;

      switch (call.method) {
        case 'onNewBlockedApp':
          final packageName = call.arguments as String;
          navigator.pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => PauseScreen(blockedAppPackage: packageName),
            ),
            (route) => false,
          );
          break;

        case 'navigateToDashboard':
          // User manually launched the app while an intervention was active
          navigator.pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => const MainScaffoldScreen(),
            ),
            (route) => false,
          );
          break;
      }
    });
  }
}
