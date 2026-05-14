import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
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

class _HomeDashboardScreenState extends State<HomeDashboardScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final appState = context.read<AppState>();
      appState.refreshStats();
      appState.checkAccessibilityService();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (mounted) {
        final appState = context.read<AppState>();
        appState.refreshStats();
        appState.checkAccessibilityService();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final size = MediaQuery.of(context).size;
    final baseWidth = size.width.clamp(320.0, 600.0);
    final today = appState.todayStats;

    // Calculate success rate
    final total = today.totalInterceptions;
    final successRate =
        total > 0 ? (today.resistedCount / total * 100).toInt() : 0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: AppTheme.offWhite,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              baseWidth * 0.06,
              size.height * 0.02,
              baseWidth * 0.06,
              size.height * 0.05,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Row — Logo + Brand Name + Settings
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Image.asset(
                          'assets/logo.png',
                          width: 32,
                          height: 32,
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '|| Pause',
                              style: GoogleFonts.inter(
                                fontSize: baseWidth * 0.055,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.softBlack,
                                letterSpacing: -0.5,
                              ),
                            ),
                            Text(
                              'Mindful Screen Time',
                              style: GoogleFonts.inter(
                                fontSize: baseWidth * 0.03,
                                fontWeight: FontWeight.w400,
                                color: AppTheme.textGray,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const SettingsScreen()),
                      ),
                      icon: const Icon(Icons.settings_outlined),
                      color: AppTheme.softBlack,
                    ),
                  ],
                ),
                SizedBox(height: size.height * 0.02),

                // Accessibility Warning
                if (!appState.isAccessibilityEnabled)
                  _buildWarningBanner(context, baseWidth),

                // Hero Card: Today's Resists
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppTheme.softBlack,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.softBlack.withValues(alpha: 0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Today\'s Focus',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: baseWidth * 0.038,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Icon(
                            Icons.shield_outlined,
                            color: Colors.white.withValues(alpha: 0.5),
                            size: 20,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            today.resistedCount.toString(),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: baseWidth * 0.16, // Big hero number
                              fontWeight: FontWeight.w700,
                              height: 1.0,
                              letterSpacing: -2,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              'interventions\nresisted',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: baseWidth * 0.035,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                SizedBox(height: size.height * 0.03),

                // Stats Grid (2x2)
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.5,
                  children: [
                    _buildGridStat(
                      label: 'Success Rate',
                      value: '$successRate%',
                      icon: Icons.pie_chart_outline,
                      baseWidth: baseWidth,
                    ),
                    _buildGridStat(
                      label: 'Current Streak',
                      value: '${appState.mindfulDaysStreak} Days',
                      icon: Icons.local_fire_department_outlined,
                      baseWidth: baseWidth,
                      isAccent: true, // Color highlight for streak
                    ),
                    _buildGridStat(
                      label: 'Proceeded',
                      value: today.proceededCount.toString(),
                      icon: Icons.login_outlined, // Entered app
                      baseWidth: baseWidth,
                    ),
                    _buildGridStat(
                      label: 'Peak Hour',
                      value: _formatHour(today.peakHour),
                      icon: Icons.access_time,
                      baseWidth: baseWidth,
                    ),
                  ],
                ),

                SizedBox(height: size.height * 0.03),

                // Weekly Activity Section
                Text(
                  'Weekly Activity',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: baseWidth * 0.05,
                      ),
                ),
                SizedBox(height: size.height * 0.015),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  decoration: AppTheme.cardDecoration,
                  child: _buildWeeklyBars(appState, baseWidth),
                ),

                SizedBox(height: size.height * 0.03),

                // Insights Section
                Text(
                  'Insights',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: baseWidth * 0.05,
                      ),
                ),
                SizedBox(height: size.height * 0.015),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: AppTheme.cardDecoration,
                  child: Column(
                    children: [
                      _buildInsightRow(
                        context: context,
                        icon: Icons.timer_outlined,
                        title: 'Time Saved Today',
                        value: '~${today.resistedCount * 5} mins',
                        baseWidth: baseWidth,
                      ),
                      const Divider(height: 32),
                      _buildInsightRow(
                        context: context,
                        icon: Icons.phone_android_outlined,
                        title: 'Top Distractor',
                        value: _getTopMapEntry(today.perAppCounts) ?? 'None',
                        baseWidth: baseWidth,
                      ),
                      const Divider(height: 32),
                      _buildInsightRow(
                        context: context,
                        icon: Icons.psychology_outlined,
                        title: 'Top Reason',
                        value: _getTopMapEntry(today.intentBreakdown) ?? 'N/A',
                        baseWidth: baseWidth,
                      ),
                      const Divider(height: 32),
                      _buildInsightRow(
                        context: context,
                        icon: Icons.emoji_events_outlined,
                        title: 'Personal Record',
                        value: '${appState.allTimeBestResist} resists/day',
                        baseWidth: baseWidth,
                        isHighlight: true,
                      ),
                    ],
                  ),
                ),

                SizedBox(height: size.height * 0.03),

                // Protected Apps Button
                ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const ProtectedAppsScreen()),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.surfaceWhite, // Inverted style
                    foregroundColor: AppTheme.softBlack,
                    side: const BorderSide(
                        color: AppTheme.softBlack, width: 1.5),
                    elevation: 0,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.apps),
                      SizedBox(width: 8),
                      Text('Manage Protected Apps'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGridStat({
    required String label,
    required String value,
    required IconData icon,
    required double baseWidth,
    bool isAccent = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: isAccent
            ? Border.all(color: AppTheme.softBlack.withValues(alpha: 0.1))
            : Border.all(color: Colors.transparent),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon,
              size: 20,
              color: AppTheme.softBlack.withValues(alpha: 0.6)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: baseWidth * 0.05,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.softBlack,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: baseWidth * 0.032,
                  color: AppTheme.textGray,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWarningBanner(BuildContext context, double baseWidth) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2), // Light Red
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_rounded,
              color: Color(0xFFDC2626), size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Service Disabled',
                  style: TextStyle(
                    fontSize: baseWidth * 0.038,
                    color: const Color(0xFF991B1B),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Enable to pause apps.',
                  style: TextStyle(
                    fontSize: baseWidth * 0.032,
                    color: const Color(0xFFB91C1C),
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Accessibility Permission'),
                  content: const Text(
                    'Pause requires the Accessibility Service permission to detect when you open restricted apps so it can show you the mindful breathing exercise.\n\nWe do not collect, store, or share your screen content or personal data.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        context.read<PlatformBridge>().openAccessibilitySettings();
                      },
                      child: const Text('I Understand'),
                    ),
                  ],
                ),
              );
            },
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Enable',
              style: TextStyle(
                fontSize: baseWidth * 0.035,
                fontWeight: FontWeight.w700,
                color: const Color(0xFFDC2626),
              ),
            ),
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
      height: 120, // Taller chart
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(stats.length, (i) {
          final s = stats[i];
          final totalH = maxVal > 0 ? (s.totalInterceptions / maxVal) * 90 : 0.0;
          final resistRatio =
              s.totalInterceptions > 0 ? s.resistedCount / s.totalInterceptions : 0.0;
          
          final isToday = i == stats.length - 1; // Last item is today

          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Bar
              Container(
                width: 12,
                height: totalH > 0 ? totalH : 4, // Min height
                decoration: BoxDecoration(
                  color: isToday ? AppTheme.softBlack : AppTheme.subtleGray,
                  borderRadius: BorderRadius.circular(6),
                ),
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  heightFactor: resistRatio,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppTheme.softBlack, // Resisted part (solid)
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                DateFormat.E().format(s.date)[0],
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                  color: isToday ? AppTheme.softBlack : AppTheme.textGray,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  String _formatHour(int hour) {
    if (hour < 0) return '--';
    if (hour == 0) return '12am';
    if (hour < 12) return '${hour}am';
    if (hour == 12) return '12pm';
    return '${hour - 12}pm';
  }

  String? _getTopMapEntry(Map<String, int> map) {
    if (map.isEmpty) return null;
    return map.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }

  Widget _buildInsightRow({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String value,
    required double baseWidth,
    bool isHighlight = false,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isHighlight ? AppTheme.softBlack.withValues(alpha: 0.05) : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: isHighlight ? AppTheme.softBlack : AppTheme.textGray,
            size: 24,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: baseWidth * 0.035,
                  color: AppTheme.textGray,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: baseWidth * 0.045,
                  color: AppTheme.softBlack,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
