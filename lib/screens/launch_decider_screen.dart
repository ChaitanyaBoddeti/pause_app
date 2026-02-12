import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../navigation/app_router.dart';
import '../app_theme.dart';

/// Entry screen that determines where to navigate based on launch source.
///
/// Shows a brief loading state while checking if the app was launched
/// from the AccessibilityService or manually, then navigates accordingly.
class LaunchDeciderScreen extends StatefulWidget {
  const LaunchDeciderScreen({super.key});

  @override
  State<LaunchDeciderScreen> createState() => _LaunchDeciderScreenState();
}

class _LaunchDeciderScreenState extends State<LaunchDeciderScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _decideRoute();
    });
  }

  Future<void> _decideRoute() async {
    if (!mounted) return;

    final router = context.read<AppRouter>();
    final screen = await router.getInitialScreen();

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Minimal loading screen — seen for < 300ms in most cases
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppTheme.softBlack,
          ),
        ),
      ),
    );
  }
}
