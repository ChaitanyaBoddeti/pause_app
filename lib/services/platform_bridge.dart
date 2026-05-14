import 'package:flutter/services.dart';

/// Clean wrapper around the MethodChannel bridge to native Android.
///
/// All platform communication goes through this single class.
class PlatformBridge {
  static const _channel = MethodChannel('pause_app/launch');

  MethodChannel get methodChannel => _channel;

  /// Callback when native pushes a new blocked app (via onNewIntent).
  void Function(String packageName)? onNewBlockedApp;

  PlatformBridge() {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (call.method == 'onNewBlockedApp') {
      final packageName = call.arguments as String?;
      if (packageName != null) {
        onNewBlockedApp?.call(packageName);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Outgoing calls (Flutter → Native)
  // ---------------------------------------------------------------------------

  /// Returns the package name that triggered this launch, or null if
  /// launched manually by the user.
  ///
  /// Includes retry logic for cold-start race condition where the
  /// MethodChannel may not be fully wired yet.
  Future<String?> getBlockedApp() async {
    for (int attempt = 0; attempt < 3; attempt++) {
      try {
        return await _channel.invokeMethod<String>('getBlockedApp');
      } on MissingPluginException {
        // Engine not ready yet — wait and retry
        await Future.delayed(const Duration(milliseconds: 200));
      }
    }
    return null; // Fallback after retries exhausted
  }

  /// Sets the cooldown for a specific app on the native side.
  /// Must be called BEFORE reopening the blocked app.
  Future<void> markAppAllowed(String packageName) async {
    try {
      await _channel.invokeMethod('markAppAllowed', {'package': packageName});
    } catch (e) {
      // Log but don't crash — cooldown is also set on Flutter side
    }
  }

  /// Opens an app by its package name using the native PackageManager.
  Future<bool> openApp(String packageName) async {
    try {
      final result = await _channel
          .invokeMethod<bool>('openApp', {'package': packageName});
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Checks whether the AccessibilityService is enabled.
  Future<bool> isAccessibilityServiceEnabled() async {
    try {
      final result =
          await _channel.invokeMethod<bool>('isAccessibilityServiceEnabled');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Pushes the protected apps list to native SharedPreferences so the
  /// AccessibilityService can read it.
  Future<void> syncProtectedApps(List<String> packageNames) async {
    try {
      await _channel
          .invokeMethod('syncProtectedApps', {'packages': packageNames});
    } catch (e) {
      // Sync failure is non-fatal — will retry on next change
    }
  }

  /// Pushes the cooldown period to native SharedPreferences.
  Future<void> syncCooldownPeriod(int seconds) async {
    try {
      await _channel
          .invokeMethod('syncCooldownPeriod', {'seconds': seconds});
    } catch (e) {
      // Non-fatal
    }
  }

  /// Opens the Android Accessibility Settings screen.
  Future<void> openAccessibilitySettings() async {
    try {
      await _channel.invokeMethod('openAccessibilitySettings');
    } catch (e) {
      // Non-fatal
    }
  }

  /// Triggers the Android Home intent to minimize the app and blocked app.
  Future<void> triggerHome() async {
    try {
      await _channel.invokeMethod('triggerHome');
    } catch (e) {
      // Non-fatal
    }
  }

  /// Returns a list of installed third-party apps with launcher activity.
  /// Each entry is a Map with 'name' and 'packageName' keys.
  Future<List<Map<String, String>>> getInstalledApps() async {
    try {
      final result = await _channel.invokeMethod('getInstalledApps');
      if (result is List) {
        return result.map((item) {
          final map = Map<String, dynamic>.from(item as Map);
          return {
            'name': map['name']?.toString() ?? '',
            'packageName': map['packageName']?.toString() ?? '',
          };
        }).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }
}
