import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../constants/quotes.dart';
import '../services/platform_bridge.dart';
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
    with TickerProviderStateMixin, WidgetsBindingObserver {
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

  bool _hasResponded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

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
    _hasResponded = true;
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
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _breathController.dispose();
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
    final size = MediaQuery.of(context).size;
    // Dynamic background gradient
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (!_hasResponded && _remainingSeconds > 0) {
          _hasResponded = true;
          _timer?.cancel();
          context.read<AppState>().recordResist(widget.blockedAppPackage);
        }
        context.read<PlatformBridge>().triggerHome();
      },
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF0F172A), // Deep Slate
                Color(0xFF1E293B), // Slaty Gray
                Color(0xFF000000), // Pure Black
              ],
              stops: [0.0, 0.5, 1.0],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                // Top: Branding
                Positioned(
                  top: 24,
                  left: 0,
                  right: 0,
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/logo.png',
                        width: 36,
                        height: 36,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '|| Pause',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.6),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),

                // Center: Breathing Animation
                Center(
                  child: AnimatedBuilder(
                    animation: _breathAnimation,
                    builder: (context, child) {
                      return CustomPaint(
                        painter: _BreathingPainter(_breathAnimation.value),
                        size: Size(size.width, size.width),
                      );
                    },
                  ),
                ),

                // Center Text: Breathe in / out
                Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 600),
                    child: Text(
                      _isInhaling ? 'Inhale' : 'Exhale',
                      key: ValueKey(_isInhaling),
                      style: AppTheme.quoteTextStyle.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 28,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 4,
                      ),
                    ),
                  ),
                ),

                // Bottom: Quote + Countdown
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
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 16,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Minimalist Countdown
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.1),
                          ),
                        ),
                        child: Text(
                          '${_remainingSeconds}s',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 1,
                          ),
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
}

/// Custom painter for the multi-layered breathing effect.
class _BreathingPainter extends CustomPainter {
  final double animationValue; // 0.6 to 1.0

  _BreathingPainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width * 0.45; // Match previous size roughly

    // Ensure we have a valid context for drawing
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Layer 1: Outer glow (faintest, largest)
    paint.color = Colors.white.withValues(alpha: 0.03);
    canvas.drawCircle(center, maxRadius * animationValue, paint);

    // Layer 2: Middle ripple
    paint.color = Colors.white.withValues(alpha: 0.05);
    canvas.drawCircle(center, maxRadius * animationValue * 0.85, paint);

    // Layer 3: Inner core
    paint.color = Colors.white.withValues(alpha: 0.1);
    canvas.drawCircle(center, maxRadius * animationValue * 0.7, paint);
    
    // Layer 4: Thin outline
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white.withValues(alpha: 0.15)
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, maxRadius * animationValue, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _BreathingPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
