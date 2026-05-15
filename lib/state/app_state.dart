import 'package:flutter/foundation.dart';

import '../data/database_helper.dart';
import '../data/preferences_helper.dart';
import '../models/daily_stats.dart';
import '../models/interception_event.dart';
import '../models/protected_app.dart';
import '../services/platform_bridge.dart';

/// Central app state managed via ChangeNotifier (Provider).
///
/// All state mutations go through this class, which persists changes
/// to the appropriate storage layer and notifies listeners.
class AppState extends ChangeNotifier {
  final DatabaseHelper _db;
  final PreferencesHelper _prefs;
  final PlatformBridge _bridge;

  AppState({
    required DatabaseHelper db,
    required PreferencesHelper prefs,
    required PlatformBridge bridge,
  })  : _db = db,
        _prefs = prefs,
        _bridge = bridge;

  DatabaseHelper get db => _db;

  // ---------------------------------------------------------------------------
  // Protected Apps
  // ---------------------------------------------------------------------------

  List<ProtectedApp> _protectedApps = [];
  List<ProtectedApp> get protectedApps => List.unmodifiable(_protectedApps);

  Future<void> addProtectedApp(ProtectedApp app) async {
    if (!_protectedApps.contains(app)) {
      _protectedApps.add(app);
      await _persistProtectedApps();
      notifyListeners();
    }
  }

  Future<void> removeProtectedApp(String packageName) async {
    _protectedApps.removeWhere((a) => a.packageName == packageName);
    await _persistProtectedApps();
    notifyListeners();
  }

  Future<void> toggleProtectedApp(String packageName, bool enabled) async {
    final idx = _protectedApps.indexWhere((a) => a.packageName == packageName);
    if (idx >= 0) {
      _protectedApps[idx] = _protectedApps[idx].copyWith(isEnabled: enabled);
      await _persistProtectedApps();
      notifyListeners();
    }
  }

  Future<void> setProtectedApps(List<ProtectedApp> apps) async {
    _protectedApps = List.from(apps);
    await _persistProtectedApps();
    notifyListeners();
  }

  Future<void> _persistProtectedApps() async {
    await _prefs.saveProtectedApps(_protectedApps);
    // Sync enabled apps to native side
    final enabledPackages = _protectedApps
        .where((a) => a.isEnabled)
        .map((a) => a.packageName)
        .toList();
    await _bridge.syncProtectedApps(enabledPackages);
  }

  bool isAppProtected(String packageName) {
    return _protectedApps.any(
        (a) => a.packageName == packageName && a.isEnabled);
  }

  String getAppDisplayName(String packageName) {
    final app = _protectedApps
        .where((a) => a.packageName == packageName)
        .firstOrNull;
    return app?.displayName ?? packageName;
  }

  // ---------------------------------------------------------------------------
  // Settings
  // ---------------------------------------------------------------------------

  int get pauseDurationSeconds => _prefs.pauseDurationSeconds;
  int get cooldownPeriodSeconds => _prefs.cooldownPeriodSeconds;
  bool get isOnboardingCompleted => _prefs.isOnboardingCompleted;

  Future<void> setPauseDuration(int seconds) async {
    await _prefs.setPauseDuration(seconds);
    notifyListeners();
  }

  Future<void> setCooldownPeriod(int seconds) async {
    await _prefs.setCooldownPeriod(seconds);
    await _bridge.syncCooldownPeriod(seconds);
    notifyListeners();
  }

  Future<void> setOnboardingCompleted() async {
    await _prefs.setOnboardingCompleted(true);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Custom Intent Reasons
  // ---------------------------------------------------------------------------

  List<String> get allReasons => _prefs.getAllReasons();
  List<String> get customReasons => _prefs.getCustomReasons();

  Future<void> addCustomReason(String reason) async {
    await _prefs.addCustomReason(reason);
    notifyListeners();
  }

  Future<void> removeCustomReason(String reason) async {
    await _prefs.removeCustomReason(reason);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Interception Events
  // ---------------------------------------------------------------------------

  DailyStats _todayStats = DailyStats(date: DateTime.now());
  DailyStats get todayStats => _todayStats;

  List<DailyStats> _weeklyStats = [];
  List<DailyStats> get weeklyStats => List.unmodifiable(_weeklyStats);

  int _mindfulDaysStreak = 0;
  int get mindfulDaysStreak => _mindfulDaysStreak;

  int _allTimeBestResist = 0;
  int get allTimeBestResist => _allTimeBestResist;

  double? _weeklyComparison;
  double? get weeklyComparison => _weeklyComparison;

  /// Records a resistance (user pressed Back/Home during pause).
  Future<void> recordResist(String packageName) async {
    final event = InterceptionEvent(
      packageName: packageName,
      appDisplayName: getAppDisplayName(packageName),
      timestamp: DateTime.now(),
      wasResisted: true,
    );
    await _db.insertEvent(event);
    await refreshStats();
  }

  /// Records proceeding with intent (user selected a reason).
  Future<void> recordProceeded(String packageName, String reason) async {
    final event = InterceptionEvent(
      packageName: packageName,
      appDisplayName: getAppDisplayName(packageName),
      timestamp: DateTime.now(),
      intentReason: reason,
      wasResisted: false,
    );
    await _db.insertEvent(event);
    await refreshStats();
  }

  // ---------------------------------------------------------------------------
  // Data Refresh
  // ---------------------------------------------------------------------------

  /// Loads all state from disk. Must be called once at startup.
  Future<void> loadAll() async {
    _protectedApps = _prefs.getProtectedApps();
    await refreshStats();
  }

  /// Refreshes stats from the database.
  Future<void> refreshStats() async {
    _todayStats = await _db.getStatsForDate();
    _weeklyStats = await _db.getWeeklyStats();
    
    final hasEnabledApps = _protectedApps.any((a) => a.isEnabled);
    _mindfulDaysStreak = await _db.getMindfulDaysStreak(hasProtectedApps: hasEnabledApps);
    
    _allTimeBestResist = await _db.getAllTimeBestResistCount();
    _weeklyComparison = await _db.getComparisonPercentage();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Accessibility Service
  // ---------------------------------------------------------------------------

  bool _isAccessibilityEnabled = false;
  bool get isAccessibilityEnabled => _isAccessibilityEnabled;

  Future<void> checkAccessibilityService() async {
    _isAccessibilityEnabled = await _bridge.isAccessibilityServiceEnabled();
    notifyListeners();
  }
}
