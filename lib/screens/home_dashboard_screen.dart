import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../services/platform_bridge.dart';
import '../state/app_state.dart';

/// Calm daily overview. The focus is on intentional choices, not scores.
class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  void _refresh() {
    if (!mounted) return;
    final state = context.read<AppState>();
    state.refreshStats();
    state.checkAccessibilityService();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final today = appState.todayStats;
    final total = today.totalInterceptions;
    final successRate =
        total == 0 ? 0 : (today.resistedCount / total * 100).round();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: AppTheme.canvas,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppTheme.canvas,
        body: SafeArea(
          child: RefreshIndicator(
            color: AppTheme.sageDark,
            onRefresh: () async => _refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppTheme.sageTint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.pause_rounded,
                          color: AppTheme.sageDark, size: 25),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pause',
                              style: Theme.of(context).textTheme.titleLarge),
                          Text('A little more intention, every day',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppTheme.mutedInk,
                                  )),
                        ],
                      ),
                    ),
                    Text(DateFormat('EEE, d MMM').format(DateTime.now()),
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: AppTheme.mutedInk,
                            )),
                  ],
                ),
                const SizedBox(height: 28),
                if (!appState.isAccessibilityEnabled)
                  _buildPermissionCard(context),
                Text(_greeting(),
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 6),
                Text(
                  total == 0
                      ? 'Your day is yours. Pause is here when you need a moment.'
                      : 'Every interruption is a chance to choose how you spend your attention.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: AppTheme.ink,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.spa_outlined,
                              color: Color(0xFFC7D8C9), size: 20),
                          const SizedBox(width: 8),
                          Text('YOUR DAY IN PAUSE',
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: Colors.white70,
                                    letterSpacing: 1.1,
                                    fontWeight: FontWeight.w600,
                                  )),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${today.resistedCount}',
                              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    height: 1,
                                  )),
                          const SizedBox(width: 10),
                          const Padding(
                            padding: EdgeInsets.only(bottom: 5),
                            child: Text('intentional pauses',
                                style: TextStyle(color: Colors.white70, fontSize: 14)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: LinearProgressIndicator(
                          value: total == 0 ? 0 : successRate / 100,
                          minHeight: 7,
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          valueColor: const AlwaysStoppedAnimation(Color(0xFFC7D8C9)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        total == 0
                            ? 'Your first pause is waiting whenever you are ready.'
                            : '$successRate% of app openings ended with a pause.',
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.trending_up_rounded,
                        value: '${appState.mindfulDaysStreak}',
                        label: 'day mindful streak',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.touch_app_outlined,
                        value: '${today.proceededCount}',
                        label: 'times you continued',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Your week',
                        style: Theme.of(context).textTheme.titleLarge),
                    Text('Last 7 days',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: AppTheme.mutedInk,
                            )),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                  decoration: AppTheme.cardDecoration,
                  child: _buildWeeklyBars(appState),
                ),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.sageTint,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lightbulb_outline_rounded,
                          color: AppTheme.sageDark, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('A gentle reminder',
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                      color: AppTheme.sageDark,
                                    )),
                            const SizedBox(height: 3),
                            Text(
                              'The goal isn’t to use your phone less every minute. It’s to use it on purpose.',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppTheme.ink,
                                    height: 1.45,
                                  ),
                            ),
                          ],
                        ),
                      ),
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

  Widget _buildPermissionCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF0DFC9)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: Color(0xFF98632F)),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Finish setting up Pause',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                SizedBox(height: 3),
                Text('Allow Accessibility access to activate your pauses.',
                    style: TextStyle(fontSize: 12, color: AppTheme.mutedInk)),
              ],
            ),
          ),
          TextButton(
            onPressed: () => context.read<PlatformBridge>().openAccessibilitySettings(),
            child: const Text('Set up'),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyBars(AppState appState) {
    final stats = appState.weeklyStats;
    final maxVal = stats.fold<int>(
        1, (max, item) => item.totalInterceptions > max
            ? item.totalInterceptions
            : max);

    return SizedBox(
      height: 126,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(stats.length, (index) {
          final item = stats[index];
          final height = item.totalInterceptions == 0
              ? 5.0
              : (item.totalInterceptions / maxVal) * 88;
          final ratio = item.totalInterceptions == 0
              ? 0.0
              : item.resistedCount / item.totalInterceptions;
          final isToday = index == stats.length - 1;
          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SizedBox(
                height: 92,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: 18,
                    height: height,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.bottomCenter,
                    child: FractionallySizedBox(
                      heightFactor: ratio.clamp(0.0, 1.0).toDouble(),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isToday ? AppTheme.sageDark : AppTheme.sage,
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(DateFormat.E().format(item.date)[0],
                  style: TextStyle(
                    fontSize: 11,
                    color: isToday ? AppTheme.sageDark : AppTheme.mutedInk,
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                  )),
            ],
          );
        }),
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning.';
    if (hour < 17) return 'Make room for what matters.';
    return 'Take a moment for yourself.';
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _MetricCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: AppTheme.sageDark),
          const SizedBox(height: 16),
          Text(value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  )),
          const SizedBox(height: 3),
          Text(label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.mutedInk,
                  )),
        ],
      ),
    );
  }
}
