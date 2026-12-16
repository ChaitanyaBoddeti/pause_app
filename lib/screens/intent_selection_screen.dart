import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../services/platform_bridge.dart';
import '../state/app_state.dart';

/// A quick, non-judgmental choice before opening a protected app.
class IntentSelectionScreen extends StatefulWidget {
  final String blockedAppPackage;
  const IntentSelectionScreen({super.key, required this.blockedAppPackage});

  @override
  State<IntentSelectionScreen> createState() => _IntentSelectionScreenState();
}

class _IntentSelectionScreenState extends State<IntentSelectionScreen>
    with WidgetsBindingObserver {
  bool _hasResponded = false;
  bool _isSaving = false;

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
      if (mounted) context.read<AppState>().recordResist(widget.blockedAppPackage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final bridge = context.read<PlatformBridge>();
    final reasons = appState.allReasons;
    final today = appState.todayStats;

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
        backgroundColor: AppTheme.canvas,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppTheme.sageTint,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.spa_outlined, color: AppTheme.sageDark),
                      ),
                    ),
                    const SizedBox(height: 30),
                    Text('A moment to choose.',
                        style: Theme.of(context).textTheme.headlineLarge),
                    const SizedBox(height: 8),
                    Text('What would you like to do in this app?',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: AppTheme.mutedInk,
                            )),
                    const SizedBox(height: 26),
                    ...reasons.asMap().entries.map((entry) {
                      final index = entry.key;
                      final reason = entry.value;
                      final icons = [
                        Icons.search_rounded,
                        Icons.chat_bubble_outline_rounded,
                        Icons.play_circle_outline_rounded,
                        Icons.work_outline_rounded,
                        Icons.more_horiz_rounded,
                      ];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(18),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: _isSaving
                                ? null
                                : () => _onReasonSelected(context, reason, appState, bridge),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 66),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppTheme.border),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: AppTheme.surfaceMuted,
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: Icon(icons[index % icons.length],
                                        color: AppTheme.sageDark, size: 20),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Text(reason,
                                        style: Theme.of(context).textTheme.titleMedium),
                                  ),
                                  const Icon(Icons.arrow_forward_rounded,
                                      size: 18, color: AppTheme.mutedInk),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(17),
                      decoration: BoxDecoration(
                        color: AppTheme.sageTint,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.favorite_border_rounded, color: AppTheme.sageDark),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              today.resistedCount == 0
                                  ? 'There’s no perfect choice here. Just make it an intentional one.'
                                  : 'You’ve already paused ${today.resistedCount} ${today.resistedCount == 1 ? 'time' : 'times'} today. That counts.',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppTheme.ink,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: TextButton(
                  onPressed: _isSaving
                      ? null
                      : () {
                          _hasResponded = true;
                          appState.recordResist(widget.blockedAppPackage);
                          bridge.triggerHome();
                        },
                  child: const Text('I’m done for now · Return to home'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onReasonSelected(
    BuildContext context,
    String reason,
    AppState appState,
    PlatformBridge bridge,
  ) async {
    if (_isSaving || _hasResponded) return;
    setState(() => _isSaving = true);
    _hasResponded = true;
    await appState.recordProceeded(widget.blockedAppPackage, reason);
    await bridge.markAppAllowed(widget.blockedAppPackage);
    if (!mounted) return;
    Navigator.of(context).pop();
    await bridge.openApp(widget.blockedAppPackage);
  }
}
