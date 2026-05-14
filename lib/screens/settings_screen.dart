import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../app_theme.dart';
import '../services/platform_bridge.dart';

/// Settings screen for configuring pause duration, cooldown, and custom reasons.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late int _pauseDuration;
  late int _cooldownPeriod;
  final _reasonController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final appState = context.read<AppState>();
    _pauseDuration = appState.pauseDurationSeconds;
    _cooldownPeriod = appState.cooldownPeriodSeconds;
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final size = MediaQuery.of(context).size;
    final baseWidth = size.width.clamp(320.0, 600.0);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: baseWidth * 0.05,
                vertical: size.height * 0.02,
              ),
              child: Row(
                children: [
                  if (Navigator.canPop(context))
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: AppTheme.softBlack),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  if (Navigator.canPop(context))
                    const SizedBox(width: 8),
                  Text(
                    'Settings',
                    style: TextStyle(
                      fontSize: baseWidth * 0.065,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.softBlack,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: baseWidth * 0.07),
                children: [
                  // Pause Duration
                  _buildSectionHeader('Pause Timer', baseWidth),
                  const SizedBox(height: 8),
                  Text(
                    '${_pauseDuration}s',
                    style: TextStyle(
                      fontSize: baseWidth * 0.055,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.softBlack,
                    ),
                  ),
                  Slider(
                    value: _pauseDuration.toDouble(),
                    min: 0,
                    max: 30,
                    divisions: 30,
                    label: '${_pauseDuration}s',
                    onChanged: (v) {
                      setState(() => _pauseDuration = v.round());
                    },
                    onChangeEnd: (v) {
                      appState.setPauseDuration(v.round());
                    },
                  ),
                  Text(
                    _pauseDuration == 0
                        ? 'No timer — goes straight to intent screen'
                        : 'Breathing pause before intent screen',
                    style: TextStyle(
                      fontSize: baseWidth * 0.034,
                      color: AppTheme.textGray,
                    ),
                  ),

                  SizedBox(height: size.height * 0.03),

                  // Cooldown Period
                  _buildSectionHeader('Grace Period', baseWidth),
                  const SizedBox(height: 8),
                  Text(
                    '${_cooldownPeriod}s',
                    style: TextStyle(
                      fontSize: baseWidth * 0.055,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.softBlack,
                    ),
                  ),
                  Slider(
                    value: _cooldownPeriod.toDouble(),
                    min: 0,
                    max: 300,
                    divisions: 60,
                    label: '${_cooldownPeriod}s',
                    onChanged: (v) {
                      setState(() => _cooldownPeriod = v.round());
                    },
                    onChangeEnd: (v) {
                      appState.setCooldownPeriod(v.round());
                    },
                  ),
                  Text(
                    'After completing the pause flow, the app won\'t interrupt again for this period',
                    style: TextStyle(
                      fontSize: baseWidth * 0.034,
                      color: AppTheme.textGray,
                    ),
                  ),

                  SizedBox(height: size.height * 0.03),

                  // Custom Intent Reasons
                  _buildSectionHeader('Custom Intent Reasons', baseWidth),
                  const SizedBox(height: 8),
                  ...appState.customReasons.map((reason) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(reason),
                        trailing: IconButton(
                          icon: Icon(Icons.close,
                              size: 18,
                              color: AppTheme.softBlack.withValues(alpha: 0.4)),
                          onPressed: () => appState.removeCustomReason(reason),
                        ),
                      )),
                  // Add new reason
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _reasonController,
                          decoration: InputDecoration(
                            hintText: 'Add a reason...',
                            filled: true,
                            fillColor: AppTheme.softBlack.withValues(alpha: 0.04),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () {
                          final text = _reasonController.text.trim();
                          if (text.isNotEmpty) {
                            appState.addCustomReason(text);
                            _reasonController.clear();
                          }
                        },
                      ),
                    ],
                  ),

                  SizedBox(height: size.height * 0.03),

                  // Accessibility Service Status
                  _buildSectionHeader('Accessibility Service', baseWidth),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: appState.isAccessibilityEnabled
                              ? Colors.green
                              : Colors.red,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        appState.isAccessibilityEnabled
                            ? 'Enabled'
                            : 'Disabled',
                        style: TextStyle(
                          fontSize: baseWidth * 0.04,
                          color: AppTheme.softBlack.withValues(alpha: 0.87),
                        ),
                      ),
                      const Spacer(),
                      if (!appState.isAccessibilityEnabled)
                        TextButton(
                          onPressed: () {
                            context
                                .read<PlatformBridge>()
                                .openAccessibilitySettings();
                          },
                          child: const Text('Enable'),
                        ),
                    ],
                  ),

                  SizedBox(height: size.height * 0.03),

                  // Privacy statement
                  _buildSectionHeader('Privacy', baseWidth),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.softBlack.withValues(alpha: 0.03),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'All your data stays on this device. Nothing is sent anywhere. No accounts, no cloud, no tracking. Just you and your intentions.',
                      style: TextStyle(
                        fontSize: baseWidth * 0.036,
                        color: AppTheme.textGray,
                        height: 1.5,
                      ),
                    ),
                  ),

                  SizedBox(height: size.height * 0.04),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, double baseWidth) {
    return Text(
      title,
      style: TextStyle(
        fontSize: baseWidth * 0.045,
        fontWeight: FontWeight.w600,
        color: AppTheme.softBlack,
      ),
    );
  }
}
