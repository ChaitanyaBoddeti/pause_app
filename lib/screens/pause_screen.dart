import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../constants/quotes.dart';
import '../state/app_state.dart';
import 'intent_selection_screen.dart';

/// Breathing-first pause screen.
///
/// Shows a calming breathing animation with a motivational quote.
/// The countdown is subtle and secondary. The breathing exercise
/// is the primary experience to break the dopamine loop.
class PauseScreen extends StatefulWidget {
  final String blockedAppPackage;

  const PauseScreen({super.key, required this.blockedAppPackage});

  @override
  State<PauseScreen> createState() => _PauseScreenState();
}

class _PauseScreenState extends State<PauseScreen>
    with TickerProviderStateMixin {
  // Breathing animation
  late AnimationController _breathController;
  late Animation<double> _breathAnimation;
  bool _isInhaling = true;

  // Countdown
  late int _remainingSeconds;
  Timer? _timer;
  bool _hasNavigated = false;

  // Quote
  late String _quote;

  @override
  void initState() {
    super.initState();

    final appState = context.read<AppState>();
    _remainingSeconds = appState.pauseDurationSeconds;

    // If pause duration is 0, go straight to intent screen
    if (_remainingSeconds == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigateToIntent();
      });
      // Still set up animation for the brief moment before navigation
      _setupBreathingAnimation();
      return;
    }

    // Pick a random quote
    _quote = mindfulQuotes[Random().nextInt(mindfulQuotes.length)];

    _setupBreathingAnimation();
    _startCountdown();
  }

  void _setupBreathingAnimation() {
    // 4 seconds per direction (inhale/exhale)
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    _breathAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _breathController, curve: Curves.easeInOut),
    );

    _breathController.addStatusListener((status) {
      if (!mounted) return;
      if (status == AnimationStatus.completed) {
        setState(() => _isInhaling = false);
        _breathController.reverse();
      } else if (status == AnimationStatus.dismissed) {
        setState(() => _isInhaling = true);
        _breathController.forward();
      }
    });

    _breathController.forward();
    _quote = mindfulQuotes[Random().nextInt(mindfulQuotes.length)];
  }

  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;

      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
        }
      });

      if (_remainingSeconds == 0 && !_hasNavigated) {
        _hasNavigated = true;
        timer.cancel();
        _navigateToIntent();
      }
    });
  }

  void _navigateToIntent() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => IntentSelectionScreen(
          blockedAppPackage: widget.blockedAppPackage,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _breathController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final circleMaxSize = size.width * 0.55;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop && _remainingSeconds > 0) {
          // User pressed back during countdown → counts as resist
          _timer?.cancel();
          context.read<AppState>().recordResist(widget.blockedAppPackage);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
              // Center: Breathing circle + prompt
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Breathing circle
                    AnimatedBuilder(
                      animation: _breathAnimation,
                      builder: (context, child) {
                        final scale = _breathAnimation.value;
                        return Container(
                          width: circleMaxSize * scale,
                          height: circleMaxSize * scale,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                Colors.white.withValues(alpha: 0.15),
                                Colors.white.withValues(alpha: 0.05),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 0.7, 1.0],
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                              width: 1.5,
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 32),

                    // Breathing prompt
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 600),
                      child: Text(
                        _isInhaling ? 'Breathe in...' : 'Breathe out...',
                        key: ValueKey(_isInhaling),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 20,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Bottom: Quote + countdown
              Positioned(
                left: 32,
                right: 32,
                bottom: size.height * 0.08,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Motivational quote
                    Text(
                      _quote,
                      textAlign: TextAlign.center,
                      style: AppTheme.quoteTextStyle.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 18, // Slightly larger for impact
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Small, subtle countdown
                    Text(
                      '${_remainingSeconds}s',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.25),
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
