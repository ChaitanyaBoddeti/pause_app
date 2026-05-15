import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../app_theme.dart';
import '../state/app_state.dart';
import '../models/daily_stats.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> with WidgetsBindingObserver {
  int _selectedDays = 1; // 1 = Today, 7 = Last 7 Days, 30 = Last 30 Days
  DailyStats? _currentStats;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadStats();
    });
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    final appState = context.read<AppState>();
    // refresh general stats in appState as well
    await appState.refreshStats();
    
    // Fetch stats for specific period
    final stats = await appState.db.getStatsForPastDays(_selectedDays);
    if (mounted) {
      setState(() {
        _currentStats = stats;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _loadStats();
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final size = MediaQuery.of(context).size;
    final baseWidth = size.width.clamp(320.0, 600.0);
    final stats = _currentStats ?? appState.todayStats;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: AppTheme.offWhite,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppTheme.offWhite,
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
                // Header
                Text(
                  'Insights',
                  style: GoogleFonts.inter(
                    fontSize: baseWidth * 0.08,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.softBlack,
                    letterSpacing: -1,
                  ),
                ),
                SizedBox(height: size.height * 0.03),

                // Timeframe Selector
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppTheme.subtleGray.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      _buildTab(1, 'Today', baseWidth),
                      _buildTab(7, '7 Days', baseWidth),
                      _buildTab(30, '30 Days', baseWidth),
                    ],
                  ),
                ),
                SizedBox(height: size.height * 0.03),

                // Weekly Comparison
                if (_selectedDays == 7 && appState.weeklyComparison != null)
                  _buildComparisonCard(appState.weeklyComparison!, baseWidth),
                
                if (_selectedDays == 7 && appState.weeklyComparison != null)
                  SizedBox(height: size.height * 0.03),

                if (_isLoading)
                  const Center(child: CircularProgressIndicator())
                else ...[
                  // Highlights Section
                  Text(
                    'Highlights',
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
                          title: _selectedDays == 1 ? 'Time Saved Today' : 'Time Saved',
                          value: '~${stats.resistedCount * 5} mins',
                          baseWidth: baseWidth,
                        ),
                        const Divider(height: 32),
                        _buildInsightRow(
                          context: context,
                          icon: Icons.phone_android_outlined,
                          title: 'Top Distractor',
                          value: _getTopMapEntry(stats.perAppCounts) ?? 'None',
                          baseWidth: baseWidth,
                        ),
                        const Divider(height: 32),
                        _buildInsightRow(
                          context: context,
                          icon: Icons.psychology_outlined,
                          title: 'Top Reason',
                          value: _getTopMapEntry(stats.intentBreakdown) ?? 'N/A',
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

                  // Intent Breakdown
                  Text(
                    'Intent Breakdown',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: baseWidth * 0.05,
                        ),
                  ),
                  SizedBox(height: size.height * 0.015),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: AppTheme.cardDecoration,
                    child: stats.intentBreakdown.isEmpty
                        ? Center(
                            child: Text(
                              'No data yet.',
                              style: TextStyle(color: AppTheme.textGray),
                            ),
                          )
                        : Column(
                            children: stats.intentBreakdown.entries.map((e) {
                              final total = stats.proceededCount;
                              final percent = total > 0 ? (e.value / total) : 0.0;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          e.key,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w500,
                                            color: AppTheme.softBlack,
                                          ),
                                        ),
                                        Text(
                                          '${(percent * 100).toStringAsFixed(0)}%',
                                          style: TextStyle(
                                            color: AppTheme.textGray,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    LinearProgressIndicator(
                                      value: percent,
                                      backgroundColor: AppTheme.subtleGray,
                                      color: AppTheme.softBlack,
                                      minHeight: 6,
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTab(int days, String label, double baseWidth) {
    final isSelected = _selectedDays == days;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (!isSelected) {
            setState(() {
              _selectedDays = days;
            });
            _loadStats();
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: baseWidth * 0.035,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected ? AppTheme.softBlack : AppTheme.textGray,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildComparisonCard(double comparison, double baseWidth) {
    final isBetter = comparison <= 0;
    final absVal = comparison.abs().toStringAsFixed(0);
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isBetter ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isBetter ? const Color(0xFFA7F3D0) : const Color(0xFFFECACA),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isBetter ? const Color(0xFFD1FAE5) : const Color(0xFFFEE2E2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isBetter ? Icons.trending_down : Icons.trending_up,
              color: isBetter ? const Color(0xFF059669) : const Color(0xFFDC2626),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isBetter ? 'Great job!' : 'Watch out',
                  style: TextStyle(
                    fontSize: baseWidth * 0.035,
                    color: isBetter ? const Color(0xFF065F46) : const Color(0xFF991B1B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'You had $absVal% ${isBetter ? 'fewer' : 'more'} interventions this week.',
                  style: TextStyle(
                    fontSize: baseWidth * 0.038,
                    color: isBetter ? const Color(0xFF064E3B) : const Color(0xFF7F1D1D),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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
            color: isHighlight ? AppTheme.softBlack.withOpacity(0.05) : Colors.transparent,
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
