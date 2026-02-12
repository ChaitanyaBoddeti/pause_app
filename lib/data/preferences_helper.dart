import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/protected_app.dart';

/// Wraps SharedPreferences for all non-event settings.
///
/// Stores:
/// - Protected apps list
/// - Pause duration and cooldown period
/// - Custom intent reasons
/// - Onboarding completed flag
/// - Per-app cooldown timestamps
class PreferencesHelper {
  static const _keyProtectedApps = 'protected_apps';
  static const _keyPauseDuration = 'pause_duration_seconds';
  static const _keyCooldownPeriod = 'cooldown_period_seconds';
  static const _keyCustomReasons = 'custom_intent_reasons';
  static const _keyOnboardingDone = 'onboarding_completed';
  static const _keyCooldownTimestamps = 'cooldown_timestamps';

  SharedPreferences? _prefs;

  /// Must be called before any other method.
  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  SharedPreferences get _p {
    assert(_prefs != null, 'PreferencesHelper.init() must be called first');
    return _prefs!;
  }

  // ---------------------------------------------------------------------------
  // Onboarding
  // ---------------------------------------------------------------------------

  bool get isOnboardingCompleted => _p.getBool(_keyOnboardingDone) ?? false;

  Future<void> setOnboardingCompleted(bool value) =>
      _p.setBool(_keyOnboardingDone, value);

  // ---------------------------------------------------------------------------
  // Protected Apps
  // ---------------------------------------------------------------------------

  List<ProtectedApp> getProtectedApps() {
    final json = _p.getString(_keyProtectedApps);
    if (json == null) return [];
    final list = jsonDecode(json) as List<dynamic>;
    return list
        .map((e) => ProtectedApp.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveProtectedApps(List<ProtectedApp> apps) async {
    final json = jsonEncode(apps.map((a) => a.toJson()).toList());
    await _p.setString(_keyProtectedApps, json);
  }

  /// Returns just the enabled package names (used for syncing to native).
  List<String> getEnabledPackageNames() {
    return getProtectedApps()
        .where((a) => a.isEnabled)
        .map((a) => a.packageName)
        .toList();
  }

  // ---------------------------------------------------------------------------
  // Settings
  // ---------------------------------------------------------------------------

  int get pauseDurationSeconds => _p.getInt(_keyPauseDuration) ?? 10;

  Future<void> setPauseDuration(int seconds) =>
      _p.setInt(_keyPauseDuration, seconds);

  int get cooldownPeriodSeconds => _p.getInt(_keyCooldownPeriod) ?? 60;

  Future<void> setCooldownPeriod(int seconds) =>
      _p.setInt(_keyCooldownPeriod, seconds);

  // ---------------------------------------------------------------------------
  // Custom Intent Reasons
  // ---------------------------------------------------------------------------

  static const List<String> defaultReasons = [
    'Checking a message',
    'Looking for something specific',
    'Just habit / boredom',
    'Something urgent',
  ];

  List<String> getCustomReasons() {
    final json = _p.getString(_keyCustomReasons);
    if (json == null) return [];
    return (jsonDecode(json) as List<dynamic>).cast<String>();
  }

  List<String> getAllReasons() {
    return [...defaultReasons, ...getCustomReasons()];
  }

  Future<void> saveCustomReasons(List<String> reasons) async {
    await _p.setString(_keyCustomReasons, jsonEncode(reasons));
  }

  Future<void> addCustomReason(String reason) async {
    final current = getCustomReasons();
    if (!current.contains(reason)) {
      current.add(reason);
      await saveCustomReasons(current);
    }
  }

  Future<void> removeCustomReason(String reason) async {
    final current = getCustomReasons();
    current.remove(reason);
    await saveCustomReasons(current);
  }

  // ---------------------------------------------------------------------------
  // Per-app Cooldown Timestamps
  // ---------------------------------------------------------------------------

  Map<String, int> _getCooldownTimestamps() {
    final json = _p.getString(_keyCooldownTimestamps);
    if (json == null) return {};
    return (jsonDecode(json) as Map<String, dynamic>)
        .map((k, v) => MapEntry(k, v as int));
  }

  Future<void> setCooldownTimestamp(String packageName) async {
    final map = _getCooldownTimestamps();
    map[packageName] = DateTime.now().millisecondsSinceEpoch;
    await _p.setString(_keyCooldownTimestamps, jsonEncode(map));
  }

  bool isWithinCooldown(String packageName) {
    final map = _getCooldownTimestamps();
    final timestamp = map[packageName];
    if (timestamp == null) return false;
    final elapsed = DateTime.now().millisecondsSinceEpoch - timestamp;
    return elapsed < (cooldownPeriodSeconds * 1000);
  }

  /// Clears all cooldown timestamps (used after reboot detection or reset).
  Future<void> clearCooldowns() async {
    await _p.remove(_keyCooldownTimestamps);
  }
}
