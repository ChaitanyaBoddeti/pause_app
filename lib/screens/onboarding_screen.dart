import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../services/platform_bridge.dart';
import '../app_theme.dart';
import 'protected_apps_screen.dart';

/// Simple onboarding flow explaining the app concept and permissions.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _currentPage = 0;
  static const _totalPages = 3;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage < _totalPages - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  Future<void> _completeOnboarding() async {
    final appState = context.read<AppState>();
    await appState.setOnboardingCompleted();

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const ProtectedAppsScreen(isFromOnboarding: true),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final baseWidth = size.width.clamp(320.0, 600.0);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _currentPage = i),
                children: [
                  _buildPage(
                    title: 'Pause',
                    subtitle:
                        'A gentle nudge to reclaim your attention from apps that steal your time.',
                    logo: Image.asset(
                      'assets/logo.png',
                      width: baseWidth * 0.35,
                      height: baseWidth * 0.35,
                    ),
                    baseWidth: baseWidth,
                    size: size,
                  ),
                  _buildPage(
                    title: 'How It Works',
                    subtitle:
                        'When you open a protected app, you\'ll take a brief breathing pause and state your intention. That\'s it.',
                    icon: '💭',
                    baseWidth: baseWidth,
                    size: size,
                  ),
                  _buildPage(
                    title: 'Your Privacy',
                    subtitle:
                        'Accessibility Service is only used to detect app launches. Your data remains private on your device.',
                    icon: '🔒',
                    baseWidth: baseWidth,
                    size: size,
                    showAccessibilityButton: true,
                  ),
                ],
              ),
            ),

            // Page indicators
            Padding(
              padding: EdgeInsets.symmetric(vertical: size.height * 0.02),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _totalPages,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _currentPage == i ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _currentPage == i
                          ? AppTheme.softBlack
                          : AppTheme.softBlack.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),

            // Button
            Padding(
              padding: EdgeInsets.only(
                left: baseWidth * 0.08,
                right: baseWidth * 0.08,
                bottom: size.height * 0.04,
              ),
              child: ElevatedButton(
                onPressed: _next,
                child: Text(
                  _currentPage == _totalPages - 1
                      ? 'Get Started'
                      : 'Continue',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage({
    required String title,
    required String subtitle,
    Widget? logo,
    String? icon,
    required double baseWidth,
    required Size size,
    bool showAccessibilityButton = false,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: baseWidth * 0.1),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (logo != null)
            logo
          else if (icon != null)
            Text(
              icon,
              style: TextStyle(fontSize: baseWidth * 0.20),
            ),
          SizedBox(height: size.height * 0.04),
          Text(
            title,
            style: TextStyle(
              fontSize: baseWidth * 0.075,
              fontWeight: FontWeight.w600,
              color: AppTheme.softBlack,
              height: 1.1,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: size.height * 0.02),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: baseWidth * 0.042,
              color: AppTheme.textGray,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          if (showAccessibilityButton) ...[
            SizedBox(height: size.height * 0.03),
            OutlinedButton.icon(
              icon: const Icon(Icons.accessibility_new),
              label: const Text('Open Accessibility Settings'),
              onPressed: () {
                context.read<PlatformBridge>().openAccessibilitySettings();
              },
            ),
          ],
        ],
      ),
    );
  }
}
