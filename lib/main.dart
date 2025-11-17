import 'dart:math' as math;
import 'dart:async';
import 'package:PatientTabletApp/kiosk_manager.dart';
import 'package:PatientTabletApp/screen_saver/screen_saveradd.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'check connection/connectivityProvider.dart';
import 'splash_screen.dart';
import 'widgets/Inactivity_detector.dart';

final String localUserID = math.Random().nextInt(10000).toString();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock orientation first
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  try {
    await AppInitializer.initialize();

    final app = ChangeNotifierProvider(
      create: (_) => ConnectivityProvider(),
      child: const MyApp(),
    );

    runApp(
      Directionality(
        textDirection: TextDirection.ltr,
        child: app,
      ),
    );
  } catch (e) {
    runApp(AppInitializer.buildErrorApp(e));
  }
}

class AppInitializer {
  static Future<void> initialize() async {
    await Hive.initFlutter();
    await Hive.openBox('userBox');
    await Firebase.initializeApp();

    // Request essential permissions silently
    await PermissionManager.requestEssentialPermissions();
  }

  static Widget buildErrorApp(dynamic error) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text('Failed to initialize app: $error'),
        ),
      ),
    );
  }
}

class PermissionManager {
  static Future<void> requestEssentialPermissions() async {
    try {
      // Request permissions without showing dialogs where possible
      final permissions = [
        Permission.camera,
        Permission.microphone,
        Permission.location,
      ];

      // Check status first, only request if needed
      for (final permission in permissions) {
        final status = await permission.status;
        if (status.isDenied) {
          await permission.request();
        }
      }
    } catch (e) {
      debugPrint('Permission error: $e');
    }
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  bool _isKioskActive = false;
  bool _backPressHandled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeInactivityDetection();
    _startKioskMode();
    _hideSystemUI();
    _setupSystemChannels();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    InactivityDetector().dispose();
    super.dispose();
  }

  // Setup system method channels to intercept back button at lower level
  void _setupSystemChannels() {
    SystemChannels.platform.setMethodCallHandler((call) async {
      if (call.method == 'SystemNavigator.routeUpdated') {
        // Intercept system navigation
        return;
      }
      if (call.method == 'routeUpdated') {
        // Block route updates that might trigger notifications
        return;
      }
      // Let other system calls through
      return null;
    });
  }

  // Override back button behavior at system level
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        // Immediately bring app back to foreground
        _hideSystemUI();
        // Reset back button handling
        _backPressHandled = false;
        break;
      case AppLifecycleState.resumed:
        break;
      case AppLifecycleState.detached:
        // Prevent app termination
        break;
      case AppLifecycleState.hidden:
        break;
    }
  }

  void _hideSystemUI() {
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
      overlays: [], // Remove all overlays
    );
  }

  Future<void> _startKioskMode() async {
    Future.delayed(Duration.zero, () {
      KioskManager.startKiosk();
    });
  }

  void _initializeInactivityDetection() {
    InactivityDetector().initialize(
      onInactive: () {
        print('🔥 INACTIVITY TRIGGERED! Navigating to ImageCarousel...');
        if (navigatorKey.currentState != null) {
          navigatorKey.currentState!.push(
            MaterialPageRoute(
              builder: (context) => const ImageCarousel(
                reportUrl: 'xyz',
              ),
            ),
          );
        }
      },
      inactivityDuration: const Duration(minutes: 10),
    );
  }

  // Enhanced back button handling to prevent notifications
  Future<bool> _onWillPop() async {
    // Mark as handled to prevent system notification
    if (!_backPressHandled) {
      _backPressHandled = true;

      // Optional: Add haptic feedback to acknowledge the press without action
      HapticFeedback.lightImpact();

      // Reset after a delay
      Future.delayed(const Duration(milliseconds: 500), () {
        _backPressHandled = false;
      });
    }

    // Always return false to disable back button
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // Modern way to disable back button
      onPopInvoked: (didPop) {
        if (!didPop) {
          // Handle back button press without allowing navigation
          HapticFeedback.lightImpact();
        }
      },
      child: MaterialApp(
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        home: const SplashScreen(),
        // Remove any system navigation
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              // Hide system gestures
              systemGestureInsets: EdgeInsets.zero,
            ),
            child: child!,
          );
        },
      ),
    );
  }
}
