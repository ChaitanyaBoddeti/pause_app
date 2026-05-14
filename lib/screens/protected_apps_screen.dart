import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../models/protected_app.dart';
import '../state/app_state.dart';
import '../services/platform_bridge.dart';
import 'home_dashboard_screen.dart';

/// Screen for selecting which installed apps should be protected.
///
/// Queries the device's PackageManager for installed launcher apps.
/// Falls back to a curated list if the native query fails (e.g. on emulator).
class ProtectedAppsScreen extends StatefulWidget {
  final bool isFromOnboarding;

  const ProtectedAppsScreen({super.key, this.isFromOnboarding = false});

  @override
  State<ProtectedAppsScreen> createState() => _ProtectedAppsScreenState();
}

class _ProtectedAppsScreenState extends State<ProtectedAppsScreen> {
  List<_InstalledAppInfo> _allApps = [];
  bool _isLoading = true;
  String _searchQuery = '';
  late Set<String> _selectedPackages;

  @override
  void initState() {
    super.initState();
    final appState = context.read<AppState>();
    _selectedPackages = appState.protectedApps
        .where((a) => a.isEnabled)
        .map((a) => a.packageName)
        .toSet();
    _loadInstalledApps();
  }

  Future<void> _loadInstalledApps() async {
    try {
      final bridge = context.read<PlatformBridge>();
      final nativeApps = await bridge.getInstalledApps();

      if (nativeApps.isNotEmpty) {
        final apps = nativeApps.map((m) {
          return _InstalledAppInfo(
            m['name'] ?? '',
            m['packageName'] ?? '',
            'Installed',
          );
        }).toList();

        if (mounted) {
          setState(() {
            _allApps = apps;
            _isLoading = false;
          });
        }
      } else {
        _loadFallbackApps();
      }
    } catch (e) {
      _loadFallbackApps();
    }
  }

  void _loadFallbackApps() {
    if (!mounted) return;
    setState(() {
      _allApps = [
        _InstalledAppInfo('YouTube', 'com.google.android.youtube', 'Video'),
        _InstalledAppInfo('Instagram', 'com.instagram.android', 'Social'),
        _InstalledAppInfo('X (Twitter)', 'com.twitter.android', 'Social'),
        _InstalledAppInfo('Facebook', 'com.facebook.katana', 'Social'),
        _InstalledAppInfo('Reddit', 'com.reddit.frontpage', 'Social'),
        _InstalledAppInfo('TikTok', 'com.zhiliaoapp.musically', 'Video'),
        _InstalledAppInfo('Snapchat', 'com.snapchat.android', 'Social'),
        _InstalledAppInfo('WhatsApp', 'com.whatsapp', 'Messaging'),
        _InstalledAppInfo('Discord', 'com.discord', 'Messaging'),
        _InstalledAppInfo('Chrome', 'com.android.chrome', 'Browser'),
        _InstalledAppInfo('Netflix', 'com.netflix.mediaclient', 'Video'),
      ];
      _isLoading = false;
    });
  }

  List<_InstalledAppInfo> get _filteredApps {
    if (_searchQuery.isEmpty) return _allApps;
    final q = _searchQuery.toLowerCase();
    return _allApps
        .where((a) =>
            a.name.toLowerCase().contains(q) ||
            a.category.toLowerCase().contains(q))
        .toList();
  }

  Map<String, List<_InstalledAppInfo>> get _groupedApps {
    final map = <String, List<_InstalledAppInfo>>{};
    for (final app in _filteredApps) {
      map.putIfAbsent(app.category, () => []).add(app);
    }
    return map;
  }

  void _toggleApp(String packageName, String displayName, bool selected) {
    setState(() {
      if (selected) {
        _selectedPackages.add(packageName);
      } else {
        _selectedPackages.remove(packageName);
      }
    });
  }

  Future<void> _save() async {
    final appState = context.read<AppState>();
    final apps = _selectedPackages.map((pkg) {
      final info = _allApps.firstWhere((a) => a.packageName == pkg,
          orElse: () => _InstalledAppInfo(pkg, pkg, 'Other'));
      return ProtectedApp(
        packageName: pkg,
        displayName: info.name,
        isEnabled: true,
      );
    }).toList();

    await appState.setProtectedApps(apps);

    if (mounted) {
      if (widget.isFromOnboarding) {
        // If coming from onboarding, we can't pop (since we pushedReplacement from onboarding)
        // Navigate to dashboard
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeDashboardScreen()),
        );
      } else {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final baseWidth = size.width.clamp(320.0, 600.0);

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: baseWidth * 0.07,
                vertical: size.height * 0.02,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (!widget.isFromOnboarding && Navigator.canPop(context))
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: AppTheme.softBlack),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      if (!widget.isFromOnboarding && Navigator.canPop(context))
                        const SizedBox(width: 8),
                      Text(
                        'Protected Apps',
                        style: TextStyle(
                          fontSize: baseWidth * 0.065,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.softBlack,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: InputDecoration(
                      hintText: 'Search apps...',
                      prefixIcon: Icon(Icons.search,
                          color: AppTheme.softBlack.withValues(alpha: 0.4)),
                      filled: true,
                      fillColor: AppTheme.softBlack.withValues(alpha: 0.04),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: EdgeInsets.symmetric(
                          horizontal: baseWidth * 0.07),
                      children: _groupedApps.entries.map((entry) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding:
                                  const EdgeInsets.only(top: 16, bottom: 8),
                              child: Text(
                                entry.key,
                                style: TextStyle(
                                  fontSize: baseWidth * 0.035,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textGray,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            ...entry.value.map((app) => _AppRow(
                                  name: app.name,
                                  isSelected: _selectedPackages
                                      .contains(app.packageName),
                                  onChanged: (v) => _toggleApp(
                                      app.packageName, app.name, v),
                                  baseWidth: baseWidth,
                                )),
                          ],
                        );
                      }).toList(),
                    ),
            ),
            Padding(
              padding: EdgeInsets.all(baseWidth * 0.07),
              child: ElevatedButton(
                onPressed: _save,
                child: Text(
                    'Save (${_selectedPackages.length} selected)'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InstalledAppInfo {
  final String name;
  final String packageName;
  final String category;

  _InstalledAppInfo(this.name, this.packageName, this.category);
}

class _AppRow extends StatelessWidget {
  final String name;
  final bool isSelected;
  final ValueChanged<bool> onChanged;
  final double baseWidth;

  const _AppRow({
    required this.name,
    required this.isSelected,
    required this.onChanged,
    required this.baseWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.softBlack.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              name.isNotEmpty ? name[0] : '?',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.softBlack.withValues(alpha: 0.6),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                fontSize: baseWidth * 0.04,
                fontWeight: FontWeight.w500,
                color: AppTheme.softBlack,
              ),
            ),
          ),
          Switch(
            value: isSelected,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
