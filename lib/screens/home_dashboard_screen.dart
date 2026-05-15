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
                    // Settings icon removed (now in bottom nav)
                  ],
                ),
                SizedBox(height: size.height * 0.02),

                // Accessibility Warning
                if (!appState.isAccessibilityEnabled)
                  _buildWarningBanner(context, baseWidth),

                // Hero Section
                Center(
                  child: Column(
                    children: [
                      SizedBox(
                        width: baseWidth * 0.55,
                        height: baseWidth * 0.55,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween<double>(begin: 0, end: total > 0 ? (successRate / 100.0) : 0),
                              duration: const Duration(milliseconds: 1500),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, child) {
                                return CircularProgressIndicator(
                                  value: value,
                                  strokeWidth: 16,
                                  backgroundColor: AppTheme.subtleGray.withOpacity(0.5),
                                  color: AppTheme.softBlack,
                                  strokeCap: StrokeCap.round,
                                );
                              },
                            ),
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    today.resistedCount.toString(),
                                    style: GoogleFonts.inter(
                                      fontSize: baseWidth * 0.22,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.softBlack,
                                      height: 1.0,
                                      letterSpacing: -2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Apps Resisted',
                                    style: TextStyle(
                                      fontSize: baseWidth * 0.035,
                                      color: AppTheme.textGray,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        _getGreeting(total, successRate),
                        style: TextStyle(
                          fontSize: baseWidth * 0.045,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.softBlack.withOpacity(0.8),
                        ),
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

  String _getGreeting(int total, int successRate) {
    if (total == 0) {
      return 'Ready for a mindful day?';
    } else if (successRate >= 80) {
      return 'You are crushing it today! 🔥';
    } else if (successRate >= 50) {
      return 'Doing great, stay mindful. 🌱';
    } else {
      return 'Stay strong, take a breath. 🍃';
    }
  }
}
