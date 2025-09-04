import 'dart:async';
import 'package:PatientTabletApp/APIServices/base_api.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import '../SerialCommunication/USB_oxymitter_sensor.dart';
import '../check connection/connectivityProvider.dart';
import 'package:http/http.dart' as http;
import 'package:PatientTabletApp/thankyoupage/thankyoupage.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'services/sensor_api_service.dart';
import 'tab_prescription_screen.dart';
import 'widgets/sensor_data_widget.dart';
import 'zego_config.dart';
import 'zego_call_manager.dart';

class CallPage extends StatefulWidget {
  final String callID;
  final String userID;
  final String userName;
  final String localUserId;
  final String id;
  final String sessionid;
  final String token;

  const CallPage({
    super.key,
    required this.callID,
    required this.userID,
    required this.userName,
    required this.id,
    required this.localUserId,
    required this.sessionid,
    required this.token,
  });

  @override
  State<CallPage> createState() => _CallPageState();
}

class _CallPageState extends State<CallPage> {
  Timer? _autoNavigationTimer;
  Timer? _disconnectionCheckTimer;
  Timer? _countdownTimer;
  late SensorApiService _apiService;
  late StreamSubscription<dynamic> sensorSubscription;
  bool _zegoInitialized = false;
  late ZegoCallManager _zegoCallManager;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  bool isPaused = false;

  // Sensor data
  double bloodOxygen = 0;
  double heartRate = 0;
  double bodyTemp = 0.0;

  // Doctor details
  String doctorName = "";
  String doctorQualification = "";
  String doctorSpeciality = "";

  // Enhanced connectivity management
  bool _isConnected = true;

  // Enhanced state management
  bool _hasNavigatedDueToDisconnection = false;

  // Page tracking
  DateTime? _pageLoadTime;
  DateTime? _disconnectionTime;

  String _callStatus = 'Initializing...';
  bool _isCallEndProcessing = false;

  @override
  void initState() {
    super.initState();

    // Add debug logging for call initialization
    print("🔐 token: ${widget.token}");
    print("🆔 sessionid: ${widget.sessionid}");

    // Track when page loads
    _pageLoadTime = DateTime.now();
    print("🟢 [${DateTime.now()}] CallPage LOADED");

    _initializeZegoCall();
    _initializeServices();
  }

  // Initialize Zego call with proper error handling
  Future<void> _initializeZegoCall() async {
    _zegoCallManager = ZegoCallManager.instance;

    // Set up callbacks
    _zegoCallManager.onCallStarted = () {
      if (mounted) {
        setState(() {
          _callStatus = 'Call active';
        });
        print("📱 [ZEGO] Call started callback");
      }
    };

    _zegoCallManager.onCallEnded = () {
      if (mounted) {
        print("📱 [ZEGO] Call ended callback");
        _handleCallEnd();
      }
    };

    _zegoCallManager.onError = (String error) {
      if (mounted) {
        setState(() {
          _callStatus = 'Error: $error';
        });
        _showConnectionStatus(error);
        print("❌ [ZEGO] Error callback: $error");
      }
    };

    _zegoCallManager.onConnectionStatusChanged = (String status) {
      if (mounted) {
        setState(() {
          _callStatus = status;
        });
        _showConnectionStatus(status);
        print("🔄 [ZEGO] Status changed: $status");
      }
    };

    // Initialize Zego SDK
    try {
      final initialized = await _zegoCallManager.initialize();
      if (initialized) {
        _zegoInitialized = true;
        await _zegoCallManager.startCall(widget.callID, widget.localUserId);
        setState(() {
          _callStatus = 'Connected';
        });
        print("✅ [ZEGO] Successfully initialized and started call");
      } else {
        setState(() {
          _callStatus = 'Failed to initialize';
        });
        print("❌ [ZEGO] Failed to initialize");
      }
    } catch (e) {
      setState(() {
        _callStatus = 'Initialization error: $e';
      });
      print("❌ [ZEGO] Exception during initialization: $e");
    }
  }

  // Initialize other services
  void _initializeServices() {
    // Initialize the API service
    _apiService = SensorApiService(
      baseUrl: baseapi,
      token: widget.token,
      sessionId: widget.sessionid,
    );

    _loadDoctorDetails();
    SerialPortService().start();
    _startListeningToSensor();

    // Start sending data to API
    _apiService.startSendingData(
      () => bloodOxygen,
      () => heartRate,
      () => bodyTemp,
    );

    // Listen to connectivity provider
    final connectivityProvider =
        Provider.of<ConnectivityProvider>(context, listen: false);
    _isConnected = connectivityProvider.isConnected;
    connectivityProvider.addListener(() {
      setState(() {
        _isConnected = connectivityProvider.isConnected;
      });
    });

    // Initialize connectivity subscription - only do this once
    _connectivitySubscription = Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> result) {
      if (!mounted) return;
      final bool isConnected = !result.contains(ConnectivityResult.none);

      print(
          "🔶 [${DateTime.now()}] Connectivity changed: ${isConnected ? 'CONNECTED' : 'DISCONNECTED'}");
      print("   Connection types: $result");

      if (mounted) {
        setState(() {
          _isConnected = isConnected;
        });

        if (!isConnected) {
          _disconnectionTime = DateTime.now();
          _apiService.pauseDataTransmission();
          print('Connection lost');
        } else {
          if (_disconnectionTime != null) {
            _apiService.resumeDataTransmission();
            print('Connection restored');
          }
        }
      }
    });
  }

  Future<void> _handleCallEnd() async {
    // Prevent multiple simultaneous call end processes
    if (_isCallEndProcessing) {
      print("📞 Call end already in progress, skipping...");
      return;
    }

    _isCallEndProcessing = true;

    final timeSinceLoad = DateTime.now().difference(_pageLoadTime!).inSeconds;
    print(
        "📞 [${DateTime.now()}] Handling call end - $timeSinceLoad seconds after page load");

    try {
      // Cancel all timers first
      _autoNavigationTimer?.cancel();
      _disconnectionCheckTimer?.cancel();
      _countdownTimer?.cancel();

      // Stop services with timeout
      try {
        _apiService.stopSendingData();
      } catch (e) {
        print("❌ Error stopping API service: $e");
      }

      try {
        await sensorSubscription.cancel();
      } catch (e) {
        print("❌ Error canceling sensor subscription: $e");
      }

      // End Zego call with timeout protection
      if (_zegoInitialized && _zegoCallManager != null) {
        try {
          await _zegoCallManager.endCall().timeout(
            const Duration(seconds: 5),
            onTimeout: () {
              print("⏰ Zego call end timed out - proceeding anyway");
            },
          );
        } catch (e) {
          print("❌ Error ending Zego call: $e");
        }
      }

      // Send API request with timeout and retry logic
      print("📞 Sending call end API...");
      bool apiSuccess = false;
      for (int attempt = 1; attempt <= 3; attempt++) {
        try {
          await _callEndedApiRequest().timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw TimeoutException('API timeout on attempt $attempt');
            },
          );
          apiSuccess = true;
          break;
        } catch (e) {
          print("❌ API attempt $attempt failed: $e");
          if (attempt < 3) {
            await Future.delayed(Duration(seconds: attempt * 2));
          }
        }
      }

      if (!apiSuccess) {
        print("❌ All API attempts failed - but continuing to navigate");
      }
    } catch (e) {
      print("❌ Error during call end process: $e");
    } finally {
      // Always navigate regardless of any failures above
      if (mounted) {
        _navigateToThankYouScreen();
      }
      _isCallEndProcessing = false;
    }
  }

// New force end method for emergency situations
  Future<void> _forceCallEnd(String reason) async {
    // Prevent multiple simultaneous call end processes
    if (_isCallEndProcessing) {
      print("🚨 Force call end already in progress, skipping...");
      return;
    }

    _isCallEndProcessing = true;

    print("🚨 [${DateTime.now()}] FORCE ENDING CALL: $reason");

    try {
      // Cancel all timers immediately
      _autoNavigationTimer?.cancel();
      _disconnectionCheckTimer?.cancel();
      _countdownTimer?.cancel();

      // Force stop all services without waiting
      try {
        _apiService.stopSendingData();
        sensorSubscription.cancel();
      } catch (e) {
        print("❌ Error force stopping services: $e");
      }

      // Force end Zego call with very short timeout
      if (_zegoInitialized && _zegoCallManager != null) {
        try {
          await _zegoCallManager.endCall().timeout(
            const Duration(seconds: 3),
            onTimeout: () {
              print("⏰ Force end Zego timeout - disposing anyway");
            },
          );
        } catch (e) {
          print("❌ Error force ending Zego: $e");
        }
      }

      // Send emergency end API with single attempt
      try {
        await _sendEmergencyEndAPI(reason).timeout(
          const Duration(seconds: 8),
          onTimeout: () {
            print("⏰ Emergency API timeout - proceeding to navigate");
          },
        );
      } catch (e) {
        print("❌ Emergency API failed: $e - but continuing");
      }
    } catch (e) {
      print("❌ Error during force call end: $e");
    } finally {
      // Always navigate no matter what
      if (mounted) {
        _navigateToThankYouScreen();
      }
      _isCallEndProcessing = false;
    }
  }

// Emergency API method for force end scenarios
  Future<void> _sendEmergencyEndAPI(String reason) async {
    print('🚨 [DEBUG] Sending emergency call end API...');
    print('🚨 [DEBUG] Reason: $reason');
    print('🚨 [DEBUG] Session ID: ${widget.sessionid}');

    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse("$baseapi/patient/end_consultation"),
      );

      request.fields['session_id'] = widget.sessionid;
      request.fields['end_reason'] = reason;
      request.fields['emergency_end'] = 'true';

      if (widget.token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer ${widget.token}';
      }

      request.headers['Content-Type'] = 'multipart/form-data';

      var response = await request.send();
      final responseBody = await response.stream.bytesToString();

      print('🚨 [DEBUG] Emergency API Status: ${response.statusCode}');
      print('🚨 [DEBUG] Emergency API Response: $responseBody');

      if (response.statusCode == 200) {
        print('✅ Emergency call end API successful');
      } else {
        print(
            '❌ Emergency call end API failed with status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error in emergency call end API: $e');
      rethrow;
    }
  }

  void _showConnectionStatus(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _isConnected ? Colors.green : Colors.orange,
          margin: const EdgeInsets.only(bottom: 200, left: 20, right: 20),
        ),
      );
    }
  }

  Future<void> _loadDoctorDetails() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      doctorName = prefs.getString('doctor_name') ?? 'Doctor';
      doctorQualification = prefs.getString('doctor_qualification') ?? '';
      doctorSpeciality = prefs.getString('doctor_speciality') ?? '';
    });
  }

  void _startListeningToSensor() {
    sensorSubscription = SerialPortService().sensorDataStream.listen((data) {
      if (mounted) {
        setState(() {
          bloodOxygen = data['bloodOxygen'] ?? 0;
          heartRate = data['heartRate'] ?? 0;
          bodyTemp = data['bodyTemp'] ?? 0;
        });
      }
    });
  }

  void showPrescriptionDialog() {
    if (mounted) {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text(
              "Bharat Tele Clinic",
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF243B6D)),
              textAlign: TextAlign.center,
            ),
            content: SizedBox(
              width: double.maxFinite,
              height: 300,
              child: Column(
                children: [
                  Expanded(
                    child: TabPrescriptionScreen(
                      sessionId: widget.sessionid,
                      token: widget.token,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Icon(
                    Icons.close,
                    color: Colors.black,
                    size: 40,
                  ),
                ),
              ),
            ],
          );
        },
      );
    }
  }

  // NEW: Navigate to the connection error screen for connectivity issues

  void _navigateToThankYouScreen() {
    final timeSinceLoad = DateTime.now().difference(_pageLoadTime!).inSeconds;
    print(
        "🚀 [${DateTime.now()}] NAVIGATING to ThankYouScreen - $timeSinceLoad seconds after page load");
    print("   Call source: ${StackTrace.current}");

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => BookingConfirmationScreen(
          token: widget.token,
        ),
      ),
    );
  }

  Future<void> _callEndedApiRequest() async {
    print('🔄 [DEBUG] Starting call end API request...');
    print('🔄 [DEBUG] Session ID: ${widget.sessionid}');
    print('🔄 [DEBUG] Token: ${widget.token}');

    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse("$baseapi/patient/end_consultation"),
      );

      request.fields['session_id'] = widget.sessionid;

      if (widget.token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer ${widget.token}';
        print('🔄 [DEBUG] Authorization header added');
      } else {
        print('⚠️ [WARNING] No authorization token found');
      }

      request.headers['Content-Type'] = 'multipart/form-data';

      var response = await request.send();

      print('📡 [DEBUG] Status Code: ${response.statusCode}');

      final responseBody = await response.stream.bytesToString();
      print('📡 [DEBUG] Response body: $responseBody');

      if (response.statusCode == 200) {
        print('✅ Call ended API request successful');
      } else {
        print(
            '❌ Call ended API request failed with status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error making call ended API request: $e');
    }
  }

  @override
  void dispose() {
    // Cancel all timers
    _autoNavigationTimer?.cancel();
    _disconnectionCheckTimer?.cancel();
    _countdownTimer?.cancel();

    // Stop API service
    _apiService.stopSendingData();

    // Cancel sensor subscription
    sensorSubscription.cancel();

    // Dispose Zego call manager
    if (_zegoInitialized) {
      _zegoCallManager.dispose();
    }

    // Clean up connectivity subscription
    _connectivitySubscription.cancel();

    // Remove the listener from provider
    final connectivityProvider =
        Provider.of<ConnectivityProvider>(context, listen: false);
    connectivityProvider.removeListener(() {
      // Handle connectivity changes
      final isConnected = connectivityProvider.isConnected;
      if (!isConnected) {
        // Show no internet screen
      }
    });

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.shortestSide >= 700;
    final topPadding =
        MediaQuery.of(context).padding.top + (isTablet ? 20 : 10);

    // Get connectivity status from provider
    final connectivityProvider = Provider.of<ConnectivityProvider>(context);
    final isConnected = connectivityProvider.isConnected;

    // Update local state based on provider
    if (_isConnected != isConnected) {
      Future.microtask(() {
        if (mounted) {
          setState(() {
            _isConnected = isConnected;
          });
        }
      });
    }

    Widget doctorInfoHeader() {
      return Positioned(
        top: topPadding,
        left: isTablet ? 20 : 12,
        right: isTablet ? null : null,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: isTablet ? 500 : MediaQuery.of(context).size.width - 24,
          ),
          padding: EdgeInsets.all(isTablet ? 16 : 12),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 6,
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Doctor Name and Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doctorName,
                      softWrap: true,
                      overflow: TextOverflow.visible,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isTablet ? 20 : 16,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.none,
                        shadows: const [
                          Shadow(
                            offset: Offset(0, 1),
                            blurRadius: 2,
                            color: Colors.black26,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$doctorQualification, $doctorSpeciality',
                      softWrap: true,
                      overflow: TextOverflow.visible,
                      style: TextStyle(
                        decoration: TextDecoration.none,
                        fontSize: isTablet ? 16 : 13,
                        color: Colors.white70,
                        shadows: const [
                          Shadow(
                            offset: Offset(0, 1),
                            blurRadius: 2,
                            color: Colors.black26,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget callStatusIndicator() {
      return Positioned(
        top: topPadding + 80,
        left: isTablet ? 20 : 12,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _zegoInitialized
                ? Colors.green.withValues(alpha: 0.8)
                : Colors.orange.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _zegoInitialized ? Icons.videocam : Icons.videocam_off,
                color: Colors.white,
                size: 16,
              ),
              const SizedBox(width: 4),
              Text(
                _callStatus,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Stack(
      children: [
        // Use the improved Zego configuration
        if (_zegoInitialized)
          ZegoUIKitPrebuiltCall(
            appID: ZegoConfig.appID,
            appSign: ZegoConfig.appSign,
            userID: widget.localUserId,
            userName: widget.localUserId,
            callID: widget.callID,
            config: _zegoCallManager.createCallConfig(
              enableCamera: true,
              enableMicrophone: true,
              enableSpeaker: true,
            ),
            events: ZegoUIKitPrebuiltCallEvents(
              onCallEnd:
                  (ZegoCallEndEvent event, VoidCallback defaultAction) async {
                print("📞 [ZEGO] Call ended: ${event.reason}");
                await _handleCallEnd();
              },
            ),
          )
        else
          // Loading screen while Zego initializes
          Container(
            color: Colors.black,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _callStatus,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Sensor data display
        Positioned(
          bottom: 80,
          left: 10,
          right: 10,
          child: SensorDataWidget(
            bloodOxygen: bloodOxygen,
            heartRate: heartRate,
            bodyTemp: bodyTemp,
          ),
        ),

        // Floating Print Button
        Positioned(
          bottom: 5,
          left: MediaQuery.of(context).size.width / 2 - 35,
          child: Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 8,
                  spreadRadius: 2,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(Icons.print, color: Color(0xFF243B6D)),
              onPressed: showPrescriptionDialog,
            ),
          ),
        ),

        // Doctor details header
        doctorInfoHeader(),

        // Call status indicator
        callStatusIndicator(),

        // Connection status indicator
        if (!_isConnected)
          Positioned(
            top: MediaQuery.of(context).padding.top + 80,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.wifi_off, color: Colors.white, size: 16),
                  SizedBox(width: 4),
                  Text(
                    'Offline',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Debug info overlay (only in debug mode)
        if (!const bool.fromEnvironment('dart.vm.product'))
          Positioned(
            bottom: 160,
            right: 10,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Debug Info:',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  Text(
                    'Call: ${widget.callID}',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  Text(
                    'User: ${widget.localUserId}',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  Text(
                    'Status: $_callStatus',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  Text(
                    'Net: ${_isConnected ? "OK" : "OFF"}',
                    style: TextStyle(
                      color: _isConnected ? Colors.green : Colors.red,
                      fontSize: 10,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
