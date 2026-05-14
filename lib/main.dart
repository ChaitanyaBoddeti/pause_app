import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app_theme.dart';
import 'data/database_helper.dart';
import 'data/preferences_helper.dart';
import 'navigation/app_router.dart';
import 'services/platform_bridge.dart';
import 'state/app_state.dart';
import 'screens/launch_decider_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();


  // Initialize persistence layer
  final prefs = PreferencesHelper();
  await prefs.init();


  final db = DatabaseHelper();
  final bridge = PlatformBridge();

  // Create app state and load from disk
  final appState = AppState(
    db: db,
    prefs: prefs,
    bridge: bridge,
  );
  await appState.loadAll();



  // Force status bar style
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));

  // Create router
  final router = AppRouter(bridge: bridge, appState: appState);

  runApp(
    MindfulPauseApp(
      appState: appState,
      bridge: bridge,
      router: router,
    ),
  );
}

class MindfulPauseApp extends StatefulWidget {
  final AppState appState;
  final PlatformBridge bridge;
  final AppRouter router;

  const MindfulPauseApp({
    super.key,
    required this.appState,
    required this.bridge,
    required this.router,
  });

  @override
  State<MindfulPauseApp> createState() => _MindfulPauseAppState();
}

class _MindfulPauseAppState extends State<MindfulPauseApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    // Set up mid-session navigation for onNewIntent pushes
    widget.router.setupMethodChannelListeners(_navigatorKey);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: widget.appState),
        Provider.value(value: widget.bridge),
        Provider.value(value: widget.router),
      ],
      child: MaterialApp(
        title: 'Pause',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        darkTheme: AppTheme.theme,
        themeMode: ThemeMode.light,
        navigatorKey: _navigatorKey,
        home: const LaunchDeciderScreen(),
      ),
    );
  }
}