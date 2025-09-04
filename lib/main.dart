import 'dart:math' as math;
import 'package:PatientTabletApp/screen_saver/screen_saveradd.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lock_task/flutter_lock_task.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'check connection/connectivityProvider.dart';
import 'splash_screen.dart';
import 'widgets/Inactivity_detector.dart';
import 'package:device_policy_manager/device_policy_manager.dart';

final String localUserID = math.Random().nextInt(10000).toString();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown, // optional, allows upside-down portrait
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
    await PermissionManager.requestAllPermissions();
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
  static Future<void> requestAllPermissions() async {
    try {
      await [
        Permission.location,
        Permission.camera,
        Permission.microphone,
      ].request();
    } catch (e) {
      // Handle permission errors silently
      debugPrint('Permission error: $e');
    }
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  bool _isAdmin = false;
  final FlutterLockTask _lockTask = FlutterLockTask();

  @override
  void initState() {
    super.initState();
    _initializeInactivityDetection();
    _startKiosk();
    hideSystemUI();
  }

  void hideSystemUI() {
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
    );
  }

  Future<void> _startKiosk() async {
    try {
      // Start lock task mode automatically
      bool started = await _lockTask.startLockTask();
      if (started) {
        debugPrint("🔒 Kiosk mode started successfully");
      } else {
        debugPrint("❌ Failed to start kiosk mode");
      }
    } catch (e) {
      debugPrint("Error starting kiosk mode: $e");
    }
  }

  void _initializeInactivityDetection() {
    InactivityDetector().initialize(
      onInactive: () {
        print('🔥 INACTIVITY TRIGGERED! Navigating to ImageCarousel...');
        if (navigatorKey.currentState != null) {
          navigatorKey.currentState!.push(
            MaterialPageRoute(
              builder: (context) => const ImageCarousel(),
            ),
          );
        }
      },
      // 🧪 TESTING: Use 30 seconds instead of 10 minutes for quick testing
      inactivityDuration: const Duration(minutes: 10),

      // 🚀 PRODUCTION: Uncomment this line and comment the line above when ready
      // inactivityDuration: const Duration(minutes: 10),
    );
  }

  @override
  void dispose() {
    InactivityDetector().dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ignore: deprecated_member_use
    return WillPopScope(
      onWillPop: () async => false, // disables back button
      child: MaterialApp(
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        home: const SplashScreen(),
      ),
    );
  }
}
