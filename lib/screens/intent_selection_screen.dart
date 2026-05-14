import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../services/platform_bridge.dart';
import '../state/app_state.dart';

/// Screen where the user selects their intent for opening the app.
///
/// Shows today's stats and intent breakdown. After selection,
/// records the event, starts the cooldown, and auto-opens the blocked app.
class IntentSelectionScreen extends StatefulWidget {
  final String blockedAppPackage;

  const IntentSelectionScreen({super.key, required this.blockedAppPackage});

  @override
  State<IntentSelectionScreen> createState() => _IntentSelectionScreenState();
}

class _IntentSelectionScreenState extends State<IntentSelectionScreen> with WidgetsBindingObserver {
  bool _hasResponded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && !_hasResponded) {
      _hasResponded = true;
      if (mounted) {
        context.read<AppState>().recordResist(widget.blockedAppPackage);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final bridge = context.read<PlatformBridge>();
    final size = MediaQuery.of(context).size;
    final baseWidth = size.width.clamp(320.0, 600.0);
    final reasons = appState.allReasons;
    final todayStats = appState.todayStats;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        if (!_hasResponded) {
          _hasResponded = true;
          appState.recordResist(widget.blockedAppPackage);
        }
        bridge.triggerHome();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: baseWidth * 0.08,
              vertical: size.height * 0.04,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Title
                Text(
                  'Why are you opening\nthis app?',
                  style: TextStyle(
                    fontSize: baseWidth * 0.07,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.softBlack.withValues(alpha: 0.9),
                    height: 1.2,
                  ),
                ),

                SizedBox(height: size.height * 0.04),

                // Intent buttons
                ...reasons.map((reason) => Padding(
                      padding: EdgeInsets.only(bottom: baseWidth * 0.03),
                      child: SizedBox(
                        height: 54,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppTheme.softBlack.withValues(alpha: 0.87),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => _onReasonSelected(
                            context,
                            reason,
                            appState,
                            bridge,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              reason,
                              style: TextStyle(
                                fontSize: baseWidth * 0.042,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    )),

                SizedBox(height: size.height * 0.03),

                // Today's stats
                Container(
                  padding: EdgeInsets.all(baseWidth * 0.05),
                  decoration: AppTheme.cardDecoration,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Today',
                        style: TextStyle(
                          fontSize: baseWidth * 0.042,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.softBlack.withValues(alpha: 0.8),
                        ),
                      ),
                      SizedBox(height: size.height * 0.01),
                      _buildStatRow('Resisted', todayStats.resistedCount,
                          baseWidth),
                      _buildStatRow('Proceeded', todayStats.proceededCount,
                          baseWidth),
                      if (todayStats.intentBreakdown.isNotEmpty) ...[
                        const Divider(height: 16),
                        ...todayStats.intentBreakdown.entries.map(
                          (e) => _buildStatRow(e.key, e.value, baseWidth),
                        ),
                      ],
                    ],
                  ),
                ),

                const Spacer(),

                // Resistance streak motivation
                if (todayStats.resistedCount > 0)
                  Padding(
                    padding: EdgeInsets.only(bottom: size.height * 0.02),
                    child: Text(
                      'You\'ve resisted ${todayStats.resistedCount} time${todayStats.resistedCount == 1 ? '' : 's'} today 💪',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.softBlack.withValues(alpha: 0.5),
                        fontSize: baseWidth * 0.038,
                        height: 1.4,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _onReasonSelected(
    BuildContext context,
    String reason,
    AppState appState,
    PlatformBridge bridge,
  ) async {
    _hasResponded = true;

    // 1. Record the interception event
    await appState.recordProceeded(widget.blockedAppPackage, reason);

    // 2. Set cooldown on native side BEFORE opening the app
    await bridge.markAppAllowed(widget.blockedAppPackage);

    // 3. Close this screen
    if (context.mounted) {
      Navigator.of(context).pop();
    }

    // 4. Open the blocked app
    await bridge.openApp(widget.blockedAppPackage);
  }

  Widget _buildStatRow(String label, int count, double baseWidth) {
    return Padding(
      padding: EdgeInsets.only(bottom: baseWidth * 0.015),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: baseWidth * 0.038,
                color: AppTheme.softBlack.withValues(alpha: 0.7),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: baseWidth * 0.038,
              fontWeight: FontWeight.w500,
              color: AppTheme.softBlack.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}
