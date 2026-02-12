import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:intl/intl.dart';
import '../app_theme.dart';
import '../state/app_state.dart';
import '../services/platform_bridge.dart';
import 'protected_apps_screen.dart';
import 'settings_screen.dart';

/// Main dashboard screen shown on manual app launch.
///
/// Displays today's stats, weekly trends, streaks, per-app breakdown,
/// and navigation to Protected Apps and Settings.
class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  @override
  void initState() {
    super.initState();
    // Refresh stats and check accessibility service on each visit
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final appState = context.read<AppState>();
      appState.refreshStats();
      appState.checkAccessibilityService();
    });
  }

  @override
  Widget build(BuildContext context) {

    final appState = context.watch<AppState>();
    final size = MediaQuery.of(context).size;
    final baseWidth = size.width.clamp(320.0, 600.0);
    final today = appState.todayStats;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: baseWidth * 0.07,
              vertical: size.height * 0.03,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Accessibility warning banner
                if (!appState.isAccessibilityEnabled)
                  _buildWarningBanner(context, baseWidth),

                // Header
                Text(
                  'Your Attention',
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    fontSize: baseWidth * 0.085,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "You're in control today.",
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: baseWidth * 0.042,
                  ),
                ),

                SizedBox(height: size.height * 0.025),

                // Quick stats row
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        label: 'Resisted',
                        value: today.resistedCount.toString(),
                        baseWidth: baseWidth,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatTile(
                        label: 'Proceeded',
                        value: today.proceededCount.toString(),
                        baseWidth: baseWidth,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatTile(
                        label: 'Total',
                        value: today.totalInterceptions.toString(),
                        baseWidth: baseWidth,
                      ),
                    ),
                  ],
                ),

                SizedBox(height: size.height * 0.02),

                // Streaks section
                Container(
                  padding: EdgeInsets.all(baseWidth * 0.05),
                  decoration: AppTheme.cardDecoration,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Streaks',
                        style: TextStyle(
                          fontSize: baseWidth * 0.042,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.softBlack,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildStreakRow(
                        '📅 Mindful days',
                        '${appState.mindfulDaysStreak} days',
                        baseWidth,
                      ),
                      _buildStreakRow(
                        '🔥 Today\'s resists',
                        today.resistedCount.toString(),
                        baseWidth,
                      ),
                      _buildStreakRow(
                        '🏆 All-time best',
                        '${appState.allTimeBestResist} in a day',
                        baseWidth,
                      ),
                    ],
                  ),
                ),

                SizedBox(height: size.height * 0.02),

                // Weekly trend (simple bar view)
                if (appState.weeklyStats.isNotEmpty)
                  Container(
                    padding: EdgeInsets.all(baseWidth * 0.05),
                    decoration: AppTheme.cardDecoration,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'This Week',
                              style: TextStyle(
                                fontSize: baseWidth * 0.042,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.softBlack,
                                ),
                            ),
                            if (appState.weeklyComparison != null)
                              Text(
                                '${appState.weeklyComparison! >= 0 ? '+' : ''}${appState.weeklyComparison!.toStringAsFixed(0)}% vs last week',
                                style: TextStyle(
                                  fontSize: baseWidth * 0.032,
                                  color: appState.weeklyComparison! <= 0
                                      ? Colors.green.shade700
                                      : Colors.red.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildWeeklyBars(appState, baseWidth),
                      ],
                    ),
                  ),

                SizedBox(height: size.height * 0.02),

                // Per-app breakdown
                if (today.perAppCounts.isNotEmpty)
                  Container(
                    padding: EdgeInsets.all(baseWidth * 0.05),
                    decoration: AppTheme.cardDecoration,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'By App',
                          style: TextStyle(
                            fontSize: baseWidth * 0.042,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.softBlack,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...today.perAppCounts.entries.map(
                          (e) => _buildStatRow(e.key, e.value, baseWidth),
                        ),
                      ],
                    ),
                  ),

                // Peak hour
                if (today.peakHour >= 0)
                  Padding(
                    padding: EdgeInsets.only(top: size.height * 0.015),
                    child: Container(
                      padding: EdgeInsets.all(baseWidth * 0.05),
                      decoration: AppTheme.cardDecoration,
                      child: Row(
                        children: [
                          Text(
                            '⏰ Peak usage hour',
                            style: TextStyle(
                              fontSize: baseWidth * 0.038,
                              color: AppTheme.softBlack.withValues(alpha: 0.87),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            _formatHour(today.peakHour),
                            style: TextStyle(
                              fontSize: baseWidth * 0.038,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.softBlack,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                SizedBox(height: size.height * 0.03),

                // Action buttons
                ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const ProtectedAppsScreen()),
                  ),
                  child: const Text('Protected Apps'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                  child: const Text('Settings'),
                ),

                SizedBox(height: size.height * 0.02),
              ],
            ),
          ),
        ),
      ),
    );
  }
  Widget _buildWarningBanner(BuildContext context, double baseWidth) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.red.shade700, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Accessibility Service is disabled. Tap to enable.',
              style: TextStyle(
                fontSize: baseWidth * 0.035,
                color: Colors.red.shade800,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios, size: 16),
            onPressed: () {
              context.read<PlatformBridge>().openAccessibilitySettings();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyBars(AppState appState, double baseWidth) {
    final stats = appState.weeklyStats;
    final maxVal = stats.fold<int>(
        1, (max, s) => s.totalInterceptions > max ? s.totalInterceptions : max);

    return SizedBox(
      height: 80,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(stats.length, (i) {
          final s = stats[i];
          final resistH = maxVal > 0 ? (s.resistedCount / maxVal) * 60 : 0.0;
          final proceedH =
              maxVal > 0 ? (s.proceededCount / maxVal) * 60 : 0.0;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Stacked bars: resisted (dark) + proceeded (light)
                  Container(
                    height: proceedH,
                    decoration: BoxDecoration(
                      color: AppTheme.softBlack.withValues(alpha: 0.15),
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(3)),
                    ),
                  ),
                  Container(
                    height: resistH,
                    decoration: BoxDecoration(
                      color: AppTheme.softBlack.withValues(alpha: 0.7),
                      borderRadius: proceedH == 0
                          ? const BorderRadius.vertical(
                              top: Radius.circular(3))
                          : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat.E().format(s.date)[0], // First letter of day (M, T, W...)
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.softBlack.withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStreakRow(String label, String value, double baseWidth) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: baseWidth * 0.038,
              color: AppTheme.softBlack.withValues(alpha: 0.7),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: baseWidth * 0.038,
              fontWeight: FontWeight.w600,
              color: AppTheme.softBlack,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, int count, double baseWidth) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: baseWidth * 0.036,
                color: AppTheme.softBlack.withValues(alpha: 0.7),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: baseWidth * 0.036,
              fontWeight: FontWeight.w500,
              color: AppTheme.softBlack.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }

  String _formatHour(int hour) {
    if (hour == 0) return '12 AM';
    if (hour < 12) return '$hour AM';
    if (hour == 12) return '12 PM';
    return '${hour - 12} PM';
  }
}

/// Compact stat tile for the top row.
class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final double baseWidth;

  const _StatTile({
    required this.label,
    required this.value,
    required this.baseWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: baseWidth * 0.04,
        vertical: baseWidth * 0.04,
      ),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: baseWidth * 0.055,
              fontWeight: FontWeight.w600,
              color: AppTheme.softBlack,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: baseWidth * 0.032,
              color: AppTheme.textGray,
            ),
          ),
        ],
      ),
    );
  }
}
