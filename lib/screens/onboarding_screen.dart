import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../services/platform_bridge.dart';
import '../app_theme.dart';
import 'protected_apps_screen.dart';

/// Onboarding flow explaining the app concept and requesting permissions.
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

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_currentPage > 0) {
          _controller.previousPage(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
          );
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.offWhite,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  children: [
                    _buildWelcomePage(baseWidth: baseWidth, size: size),
                    _buildPage(
                      title: 'How It Works',
                      subtitle:
                          'When you open a protected app, you\'ll take a brief breathing pause and state your intention. That\'s it.',
                      icon: '💭',
                      baseWidth: baseWidth,
                      size: size,
                    ),
                    _buildPage(
                      title: 'Accessibility Permission',
                      subtitle:
                          'Pause requires the Accessibility Service permission to detect when you open restricted apps so it can show you the mindful breathing exercise.\n\nWe do not collect, store, or share your screen content or personal data.',
                      icon: '🔒',
                      baseWidth: baseWidth,
                      size: size,
                      showAccessibilityButton: true,
                    ),
                  ],
                ),
              ),

              // Page dots
              Padding(
                padding: EdgeInsets.symmetric(vertical: size.height * 0.022),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _totalPages,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _currentPage == i ? 28 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _currentPage == i
                            ? AppTheme.softBlack
                            : AppTheme.softBlack.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),

              // CTA Button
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
      ),
    );
  }

  /// First page — full branded welcome with logo
  Widget _buildWelcomePage({
    required double baseWidth,
    required Size size,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: baseWidth * 0.1),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Logo image
          Image.asset(
            'assets/logo.png',
            width: baseWidth * 0.30,
            height: baseWidth * 0.30,
          ),
          SizedBox(height: size.height * 0.025),
          // App name styled exactly like the logo
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '|| ',
                  style: GoogleFonts.inter(
                    fontSize: baseWidth * 0.1,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.softBlack,
                    letterSpacing: -1,
                  ),
                ),
                TextSpan(
                  text: 'Pause',
                  style: GoogleFonts.inter(
                    fontSize: baseWidth * 0.1,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.softBlack,
                    letterSpacing: -1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Mindful Screen Time',
            style: GoogleFonts.inter(
              fontSize: baseWidth * 0.038,
              fontWeight: FontWeight.w400,
              color: AppTheme.textGray,
              letterSpacing: 0.4,
            ),
          ),
          SizedBox(height: size.height * 0.045),
          Text(
            'A gentle nudge to reclaim your attention from apps that steal your time.',
            style: GoogleFonts.inter(
              fontSize: baseWidth * 0.042,
              color: AppTheme.textGray,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPage({
    required String title,
    required String subtitle,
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
          if (icon != null)
            Container(
              width: baseWidth * 0.28,
              height: baseWidth * 0.28,
              decoration: BoxDecoration(
                color: AppTheme.subtleGray,
                borderRadius: BorderRadius.circular(baseWidth * 0.08),
              ),
              alignment: Alignment.center,
              child: Text(
                icon,
                style: TextStyle(fontSize: baseWidth * 0.15),
              ),
            ),
          SizedBox(height: size.height * 0.04),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: baseWidth * 0.075,
              fontWeight: FontWeight.w700,
              color: AppTheme.softBlack,
              height: 1.1,
              letterSpacing: -0.5,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: size.height * 0.02),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: baseWidth * 0.042,
              color: AppTheme.textGray,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
          if (showAccessibilityButton) ...[
            SizedBox(height: size.height * 0.04),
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
