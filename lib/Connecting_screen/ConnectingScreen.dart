// import 'dart:async';
// import 'dart:math';
// import 'package:flutter/material.dart';
// import 'package:geolocator/geolocator.dart';
// import 'dart:convert';
// import 'package:http/http.dart' as http;
// import 'package:shared_preferences/shared_preferences.dart';
// import '../ApiServices/base_api.dart';
// import '../VideoCall/call_page.dart';
// import '../screen_saver/screen_saveradd.dart';
// import 'Services/consultation_service.dart';
// import 'widgets/refund_dialog.dart';
//
// class ConnectingScreen extends StatefulWidget {
//   final String token;
//   final String speciality;
//   final String sessionId;
//   final String? qrCodeId;
//
//   const ConnectingScreen({
//     super.key,
//     required this.token,
//     required this.speciality,
//     required this.sessionId,
//     required this.qrCodeId,
//   });
//
//   @override
//   _ConnectingScreenState createState() => _ConnectingScreenState();
// }
//
// class _ConnectingScreenState extends State<ConnectingScreen>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animationController;
//   late ConsultationService _consultationService;
//   late StreamSubscription<ConsultationStatusData> _statusSubscription;
//   late StreamSubscription<String> _errorSubscription;
//
//   int _quoteIndex = 0;
//   Timer? _quoteTimer;
//   String _statusMessage = '';
//   bool _isExpired = false;
//   Timer? _timeoutTimer;
//   bool _hasTimedOut = false;
//   bool _hasBackendError = false;
//   int _remainingSeconds = 15;
//   bool _showCountdown = false;
//   String? _currentSessionId; // Track current session ID
//
//   final List<String> _quotes = [
//     "Thank you for your patience",
//     "A doctor will be with you shortly",
//     "We're experiencing a slight delay\nYou'll be connected soon",
//     "Our doctors are attending to other patients.\nPlease hold on a little longer",
//     "We apologize for the wait.",
//     "Your health is our priority.\nThank you for understanding",
//     "You're in the queue",
//   ];
//   final GeolocatorPlatform _geolocator = GeolocatorPlatform.instance;
//
//   @override
//   void initState() {
//     super.initState();
//
//
//     // Listen to consultation service stream
//     _consultationService.statusStream.listen((statusData) {
//       if (statusData.status == ConsultationStatus.accepted) {
//         _handleCallAccepted(statusData); // ✅ navigation happens in UI
//       }
//     }, onError: (err) {
//       print("❌ Error from consultation service: $err");
//     });
//     _setupUI();
//     _setupConsultationService();
//     _initializeConsultation();
//     _startTimeoutTimer();
//   }
//
//   void _setupUI() {
//     _animationController = AnimationController(
//       vsync: this,
//       duration: const Duration(seconds: 4),
//     )..repeat();
//
//     _quoteTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
//       if (mounted) {
//         setState(() {
//           _quoteIndex = (_quoteIndex + 1) % _quotes.length;
//         });
//       }
//     });
//   }
//
//   void _setupConsultationService() {
//     _consultationService = ConsultationService();
//
//     _statusSubscription = _consultationService.statusStream.listen(
//       _handleStatusUpdate,
//       onError: (error) {
//         print("Status stream error: $error");
//         if (mounted) {
//           setState(() {
//             _hasBackendError = true;
//           });
//         }
//       },
//     );
//
//     _errorSubscription = _consultationService.errorStream.listen(
//       _handleError,
//       onError: (error) {
//         print("Error stream error: $error");
//         if (mounted) {
//           setState(() {
//             _hasBackendError = true;
//           });
//         }
//       },
//     );
//   }
//
//   void _startTimeoutTimer() {
//     // Check for backend errors early (10 seconds)
//     _timeoutTimer = Timer(const Duration(seconds: 10), () {
//       if (!mounted || _hasTimedOut || _isExpired) return;
//
//       if (_hasBackendError) {
//         // Backend error path - show immediate countdown
//         setState(() {
//           _showCountdown = true;
//           _remainingSeconds = 15;
//         });
//
//         _timeoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
//           if (!mounted || _hasTimedOut || _isExpired) {
//             timer.cancel();
//             return;
//           }
//
//           setState(() {
//             _remainingSeconds--;
//           });
//
//           if (_remainingSeconds <= 0) {
//             timer.cancel();
//             _handleTimeout();
//           }
//         });
//       } else {
//         // No backend error - continue with longer timeout for "no doctor found"
//         _timeoutTimer = Timer(const Duration(seconds: 65), () {
//           // 75 total seconds
//           if (!mounted || _hasTimedOut || _isExpired) return;
//
//           // Show countdown for "no doctor available" scenario
//           setState(() {
//             _showCountdown = true;
//             _remainingSeconds = 15;
//           });
//
//           _timeoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
//             if (!mounted || _hasTimedOut || _isExpired) {
//               timer.cancel();
//               return;
//             }
//
//             setState(() {
//               _remainingSeconds--;
//             });
//
//             if (_remainingSeconds <= 0) {
//               timer.cancel();
//               _handleTimeout();
//             }
//           });
//         });
//       }
//     });
//   }
//
//   void _handleTimeout() {
//     if (_hasTimedOut || _isExpired || !mounted) return;
//
//     setState(() {
//       _hasTimedOut = true;
//       _showCountdown = false;
//     });
//
//     print("CONSULTATION TIMEOUT AFTER 25 SECONDS");
//     _showRefundDialog();
//   }
//
//   void _restartConsultationMonitoring() {
//     print("RESTARTING CONSULTATION WITH FRESH API CALL");
//
//     // Reset all timeout and error states
//     setState(() {
//       _hasTimedOut = false;
//       _showCountdown = false;
//       _hasBackendError = false;
//       _remainingSeconds = 15;
//       _statusMessage = 'Making new consultation request...';
//     });
//
//     // Cancel existing timers
//     _timeoutTimer?.cancel();
//
//     // Stop current monitoring
//     _consultationService.stopMonitoring();
//
//     // Make fresh consultation request
//     _initializeNewConsultation();
//   }
//
//   Future<void> _initializeNewConsultation() async {
//     try {
//       setState(() {
//         _statusMessage = 'Getting new session from backend...';
//       });
//
//       // Get new session ID from backend instead of generating locally
//       String? newSessionId = await _getSessionIdFromBackend();
//
//       _currentSessionId = newSessionId;
//
//       if (newSessionId == null || newSessionId.isEmpty) {
//         throw Exception("Failed to get session ID from backend");
//       }
//
//       setState(() {
//         _statusMessage = 'Starting new consultation session...';
//       });
//
//       // Initialize with backend session ID
//       await _consultationService.initializeConsultation(
//         token: widget.token,
//         speciality: widget.speciality,
//         sessionId: widget.sessionId,
//       );
//
//       // Restart timeout timer for new session
//       _startTimeoutTimer();
//
//       setState(() {
//         _statusMessage = 'Looking for available doctors...';
//       });
//
//       print("NEW CONSULTATION SESSION STARTED: $newSessionId");
//     } catch (e) {
//       print("ERROR STARTING NEW CONSULTATION: $e");
//
//       if (mounted) {
//         setState(() {
//           _hasBackendError = true;
//           _statusMessage = 'Failed to start new session: $e';
//         });
//       }
//     }
//   }
//
//   // Function to get session ID from backend (integrated from your original code)
//   Future<String?> _getSessionIdFromBackend() async {
//     try {
//       print("📋 REQUESTING NEW SESSION ID FROM BACKEND");
//
//       // Get location data
//       Position? position;
//       try {
//         position = await _geolocator.getCurrentPosition();
//         print("📍 LOCATION: ${position.latitude}, ${position.longitude}");
//       } catch (e) {
//         print("⚠️ LOCATION ERROR: $e");
//       }
//
//       // Get enterprise_id from shared preferences
//       SharedPreferences prefs = await SharedPreferences.getInstance();
//       String enterpriseId = prefs.getString('enterprise_id') ?? '5';
//
//       // Create form data request
//       final response = await http.get(
//         Uri.parse('$baseapi/tab/check_pay_status/${widget.qrCodeId}'),
//         headers: {
//           'Authorization': 'Bearer ${widget.token}',
//           'Content-Type': 'application/json',
//         },
//       );
//
//       print('📥 Session ID response status: ${response.statusCode}');
//       print('📄 Session ID response body: ${response.body}');
//       // print("📤 NEW SESSION REQUEST BODY: ${request.fields}");
//       print("🔶 API URL: $baseapi/patient/request_consultation");
//
//       // Send the request
//
//       print("📥 NEW SESSION RESPONSE STATUS: ${response.statusCode}");
//       print("📥 NEW SESSION RESPONSE BODY: ${response.body}");
//
//       if (response.statusCode == 200) {
//         var jsonResponse = jsonDecode(response.body);
//         print("✅ NEW SESSION PARSED RESPONSE: ${jsonEncode(jsonResponse)}");
//
//         if (jsonResponse.containsKey('session_id')) {
//           String newSessionId = jsonResponse['session_id'].toString();
//           print("🎯 NEW SESSION ID RECEIVED: $newSessionId");
//           return newSessionId;
//         } else {
//           print("❌ NO SESSION ID IN RESPONSE");
//           return null;
//         }
//       } else {
//         print("❌ NEW SESSION REQUEST FAILED: ${response.statusCode}");
//         print("❌ ERROR RESPONSE: ${response.body}");
//         return null;
//       }
//     } catch (e) {
//       print("❌❌ EXCEPTION DURING NEW SESSION REQUEST: $e");
//       return null;
//     }
//   }
//
//   Future<void> _initializeConsultation() async {
//     print("CONNECTING SCREEN INITIALIZED");
//     print("Token Length: ${widget.token.length}");
//     print("Speciality: ${widget.speciality}");
//     print("Session ID: ${widget.sessionId}");
//
//     try {
//       await _consultationService.initializeConsultation(
//         token: widget.token,
//         speciality: widget.speciality,
//         sessionId: widget.sessionId,
//       );
//     } catch (e) {
//       print("INITIALIZATION FAILED: $e");
//
//       if (mounted) {
//         setState(() {
//           _hasBackendError = true;
//         });
//         _handleError("Failed to start consultation: $e");
//       }
//     }
//   }
//
//   void _handleStatusUpdate(ConsultationStatusData statusData) {
//     print("🎬 _handleStatusUpdate CALLED with status: ${statusData.status}");
//     print("📞 Meeting ID in status: ${statusData.meetingId}");
//     print("👤 Patient ID in status: ${statusData.patientId}");
//     print("🔍 Mounted: $mounted, HasTimedOut: $_hasTimedOut");
//
//     if (!mounted || _hasTimedOut) {
//       print(
//           "❌ Skipping status update - mounted: $mounted, timedOut: $_hasTimedOut");
//       return;
//     }
//
//     // Reset backend error flag on successful status update
//     if (_hasBackendError) {
//       setState(() {
//         _hasBackendError = false;
//       });
//     }
//
//     setState(() {
//       switch (statusData.status) {
//         case ConsultationStatus.pending:
//           if (statusData.timeRemaining != null) {
//             _statusMessage =
//                 "Session: pending\nTime remaining: ${statusData.timeRemaining} seconds";
//           } else {
//             _statusMessage = "Status: pending";
//           }
//           break;
//
//         case ConsultationStatus.accepted:
//           print("🚨 ACCEPTED STATUS DETECTED IN UI!");
//           _statusMessage = "Doctor found! Connecting...";
//           _timeoutTimer?.cancel();
//           setState(() {
//             _hasTimedOut = false;
//             _showCountdown = false;
//             _hasBackendError = false;
//           });
//           print("🎬 ABOUT TO CALL _handleCallAccepted");
//           _handleCallAccepted(statusData);
//           break;
//
//         case ConsultationStatus.expired:
//           _statusMessage = "Session expired";
//           _isExpired = true;
//           _timeoutTimer?.cancel();
//           _showSessionExpiredDialog();
//           break;
//
//         case ConsultationStatus.cancelled:
//           _statusMessage = "Consultation cancelled";
//           _timeoutTimer?.cancel();
//           _showCancelledDialog();
//           break;
//
//         case ConsultationStatus.unknown:
//           _statusMessage = "Status: ${statusData.status}";
//           setState(() {
//             _hasBackendError = true;
//           });
//           break;
//       }
//     });
//   }
//
//   Future<void> _handleCallAccepted(ConsultationStatusData statusData) async {
//     if (statusData.meetingId == null || statusData.patientId == null) {
//       print("Missing call data");
//       if (mounted) {
//         setState(() {
//           _hasBackendError = true;
//         });
//       }
//       return;
//     }
//
//     try {
//       SharedPreferences prefs = await SharedPreferences.getInstance();
//       String? doctorName = prefs.getString('doctor_name') ?? 'Doctor';
//       String sessionId = _consultationService.currentSessionId ?? '';
//
//       print("NAVIGATING TO CALL");
//       print("Meeting ID: ${statusData.meetingId}");
//       print("Patient ID: ${statusData.patientId}");
//       print("Doctor Name: $doctorName");
//
//       if (mounted) {
//         Navigator.pushReplacement(
//           context,
//           MaterialPageRoute(
//             builder: (context) => CallPage(
//               callID: statusData.meetingId!,
//               userID: statusData.patientId.toString(),
//               userName: doctorName,
//               token: widget.token,
//               id: statusData.meetingId!,
//               localUserId: statusData.patientId.toString(),
//               sessionid: sessionId,
//             ),
//           ),
//         );
//       }
//     } catch (e) {
//       print("ERROR NAVIGATING TO CALL: $e");
//       if (mounted) {
//         setState(() {
//           _hasBackendError = true;
//         });
//         _handleError("Error starting call: $e");
//       }
//     }
//   }
//
//   void _handleError(String error) {
//     if (!mounted) return;
//
//     print("UI ERROR: $error");
//
//     setState(() {
//       _statusMessage = error;
//       _hasBackendError = true;
//     });
//   }
//
//   void _showRefundDialog() {
//     if (!mounted) return;
//
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (BuildContext context) {
//         return RefundDialog(
//           sessionId: widget.sessionId,
//           token: widget.token,
//           onRefundSuccess: () {
//             Navigator.of(context).pop(); // Close dialog
//             _navigateToHome();
//           },
//           onRefundFailed: (error) {
//             Navigator.of(context).pop(); // Close dialog
//             _handleError("Refund failed: $error");
//           },
//           onWaitSelected: () {
//             // This callback handles the "Wait" button
//             _restartConsultationMonitoring();
//           },
//         );
//       },
//     );
//   }
//
//   void _showSessionExpiredDialog() {
//     if (!mounted) return;
//
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (BuildContext context) {
//         return AlertDialog(
//           title: const Text("Session Expired"),
//           content: const Text(
//               "Your consultation session has expired. Please try again."),
//           actions: [
//             TextButton(
//               onPressed: () => _navigateToHome(),
//               child: const Text("OK"),
//             ),
//           ],
//         );
//       },
//     );
//   }
//
//   void _showCancelledDialog() {
//     if (!mounted) return;
//
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (BuildContext context) {
//         return AlertDialog(
//             title: const Text("Consultation Cancelled"),
//             content: const Text("The consultation has been cancelled."),
//             actions: [
//               TextButton(
//                 onPressed: () => _navigateToHome(),
//                 child: const Text("OK"),
//               )
//             ]);
//       },
//     );
//   }
//
//   void _navigateToHome() {
//     if (mounted) {
//       if (Navigator.of(context).canPop()) {
//         Navigator.of(context).pop(); // Close dialog if open
//       }
//       Navigator.pushReplacement(
//         context,
//         MaterialPageRoute(builder: (context) => const ImageCarousel()),
//       );
//     }
//   }
//
//   void _cancelConsultation() {
//     print("USER CANCELLED CONSULTATION");
//     print("Debug Data: ${_consultationService.debugData}");
//
//     _consultationService.stopMonitoring();
//     _timeoutTimer?.cancel();
//
//     if (mounted) {
//       Navigator.pushReplacement(
//         context,
//         MaterialPageRoute(builder: (context) => const ImageCarousel()),
//       );
//     }
//   }
//
//   @override
//   void dispose() {
//     _animationController.dispose();
//     _quoteTimer?.cancel();
//     _timeoutTimer?.cancel();
//     _statusSubscription.cancel();
//     _errorSubscription.cancel();
//     _consultationService.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       body: SafeArea(
//         child: Stack(
//           children: [
//             _buildMainContent(),
//             if (!const bool.fromEnvironment('dart.vm.product'))
//               _buildDebugInfo(),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildMainContent() {
//     return Column(
//       children: [
//         Expanded(
//           child: Center(
//             child: Column(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 _buildAnimatedIcon(),
//                 const SizedBox(height: 40),
//                 _buildQuoteText(),
//                 const SizedBox(height: 20),
//                 _buildStatusMessage(),
//                 if (_showCountdown && _hasBackendError) _buildCountdownWidget(),
//                 const SizedBox(height: 40),
//                 if (!_hasTimedOut) _buildLoadingIndicator(),
//               ],
//             ),
//           ),
//         ),
//         if (!_hasTimedOut) _buildCancelButton(),
//       ],
//     );
//   }
//
//   Widget _buildCountdownWidget() {
//     return Container(
//       margin: const EdgeInsets.only(top: 20),
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//       decoration: BoxDecoration(
//         color: Colors.orange.shade50,
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: Colors.orange.shade300),
//       ),
//       child: Column(
//         children: [
//           Text(
//             "Backend connection issue detected",
//             style: TextStyle(
//               fontSize: 12,
//               fontWeight: FontWeight.w500,
//               color: Colors.orange.shade600,
//             ),
//           ),
//           const SizedBox(height: 4),
//           Text(
//             "Connection timeout in ${_remainingSeconds}s",
//             style: TextStyle(
//               fontSize: 14,
//               fontWeight: FontWeight.w500,
//               color: Colors.orange.shade700,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildAnimatedIcon() {
//     return AnimatedBuilder(
//       animation: _animationController,
//       builder: (context, child) {
//         return Transform.rotate(
//           angle: _animationController.value * 2 * pi,
//           child: Container(
//             width: 120,
//             height: 120,
//             decoration: BoxDecoration(
//               color: _hasTimedOut || _hasBackendError
//                   ? Colors.red.shade50
//                   : Colors.blue.shade50,
//               shape: BoxShape.circle,
//               border: Border.all(
//                 color: _hasTimedOut || _hasBackendError
//                     ? Colors.red.shade200
//                     : Colors.blue.shade200,
//                 width: 3,
//               ),
//             ),
//             child: Icon(
//               _hasTimedOut || _hasBackendError
//                   ? Icons.error_outline
//                   : Icons.medical_services,
//               size: 60,
//               color: _hasTimedOut || _hasBackendError
//                   ? Colors.red.shade600
//                   : Colors.blue.shade600,
//             ),
//           ),
//         );
//       },
//     );
//   }
//
//   Widget _buildQuoteText() {
//     if (_hasTimedOut) {
//       return const Padding(
//         padding: EdgeInsets.symmetric(horizontal: 40),
//         child: Text(
//           "Connection Timeout",
//           style: TextStyle(
//             fontSize: 18,
//             fontWeight: FontWeight.w600,
//             color: Colors.red,
//           ),
//           textAlign: TextAlign.center,
//         ),
//       );
//     }
//
//     if (_hasBackendError && !_hasTimedOut) {
//       return const Padding(
//         padding: EdgeInsets.symmetric(horizontal: 40),
//         child: Text(
//           "Experiencing connection issues\nPlease wait while we reconnect...",
//           style: TextStyle(
//             fontSize: 18,
//             fontWeight: FontWeight.w500,
//             color: Colors.orange,
//           ),
//           textAlign: TextAlign.center,
//         ),
//       );
//     }
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 40),
//       child: Text(
//         _quotes[_quoteIndex],
//         style: const TextStyle(
//           fontSize: 18,
//           fontWeight: FontWeight.w500,
//           color: Colors.black87,
//         ),
//         textAlign: TextAlign.center,
//       ),
//     );
//   }
//
//   Widget _buildStatusMessage() {
//     if (_statusMessage.isEmpty) return const SizedBox.shrink();
//
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 40),
//       child: Text(
//         _statusMessage,
//         style: TextStyle(
//           fontSize: 14,
//           color:
//               _hasBackendError ? Colors.orange.shade600 : Colors.grey.shade600,
//         ),
//         textAlign: TextAlign.center,
//       ),
//     );
//   }
//
//   Widget _buildLoadingIndicator() {
//     return CircularProgressIndicator(
//       valueColor: AlwaysStoppedAnimation<Color>(
//           _hasBackendError ? Colors.orange.shade600 : Colors.blue.shade600),
//     );
//   }
//
//   Widget _buildCancelButton() {
//     return Padding(
//       padding: const EdgeInsets.all(20),
//       child: SizedBox(
//         width: double.infinity,
//         child: ElevatedButton(
//           onPressed: _cancelConsultation,
//           style: ElevatedButton.styleFrom(
//             backgroundColor: Colors.grey.shade300,
//             foregroundColor: Colors.black87,
//             padding: const EdgeInsets.symmetric(vertical: 15),
//             shape: RoundedRectangleBorder(
//               borderRadius: BorderRadius.circular(10),
//             ),
//           ),
//           child: const Text(
//             "Cancel",
//             style: TextStyle(
//               fontSize: 16,
//               fontWeight: FontWeight.w500,
//             ),
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildDebugInfo() {
//     return Positioned(
//       top: 10,
//       right: 10,
//       child: Container(
//         padding: const EdgeInsets.all(8),
//         decoration: BoxDecoration(
//           color: Colors.black54,
//           borderRadius: BorderRadius.circular(8),
//         ),
//         child: Text(
//           'Stage: ${_consultationService.debugData['last_status'] ?? 'unknown'}\n'
//           'Checks: ${_consultationService.debugData['status_check_count'] ?? 0}\n'
//           'Backend Error: ${_hasBackendError ? 'YES' : 'NO'}\n'
//           'Timeout: ${_hasTimedOut ? 'YES' : 'NO'}',
//           style: const TextStyle(
//             color: Colors.white,
//             fontSize: 12,
//           ),
//         ),
//       ),
//     );
//   }
// }
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../APIServices/base_api.dart';
import '../VideoCall/call_page.dart';
import '../screen_saver/screen_saveradd.dart';
//import '../utils/location_service.dart'; // Import the new LocationService

class ConnectingScreen extends StatefulWidget {
  final String token;
  final String speciality;
  final String sessionId;

  const ConnectingScreen({
    super.key,
    required this.token,
    required this.speciality,
    required this.sessionId,
    Map<String, dynamic>? doctorDetails,
    String? qrCodeId,
  });

  @override
  _ConnectingScreenState createState() => _ConnectingScreenState();
}

class _ConnectingScreenState extends State<ConnectingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  int _quoteIndex = 0;
  final List<String> quotes = [
    "Thank you for your patience\n",
    "A doctor will be with you shortly\n",
    "We're experiencing a slight delay\nYou'll be connected soon\n",
    "Our doctors are attending to other patients.\nPlease hold on a little longer\n",
    "We apologize for the wait.\n",
    "Your health is our priority.\nThank you for understanding",
    "You're in the queue",
  ];

  final GeolocatorPlatform _geolocator = GeolocatorPlatform.instance;

  String errorMessage = '';
  String? sessionId = '';
  String? meetingId = '';
  bool isExpired = false;
  bool isWaitingForResponse = false;
  DateTime? lastWaitClickTime;
  Timer? statusCheckTimer;

  // Elapsed time tracking
  int _elapsedSeconds = 0;
  final int _maxWaitTime = 100; // 100 seconds max wait time
  Timer? _elapsedTimer;
  bool _isSearchTimerActive = false;

  // Debug tracking
  final Map<String, dynamic> _debugData = {
    'initialization_time': DateTime.now().toIso8601String(),
    'session_attempts': 0,
    'status_check_count': 0,
    'last_status': 'initializing',
  };

  Map<String?, String?> specialityMapping = {
    "General Physician": "1",
    "Gynecologist": "2",
    "Dermatologist": "3",
    "Sexologist": "4",
    "Psychiatrist": "5",
    "Gastroenterologist": "6",
    "Pediatrician": "7",
    "ENT Specialist": "8",
    "Urologist": "9",
    "Orthopedist": "10",
    "Neurologist": "11",
    "Cardiologist": "12",
    "Nutritionist/Dietitian": "13",
    "Diabetology": "14",
    "Eye & Vision": "15",
    "Dentist": "16",
    "Pulmonologist": "17",
    "Ayurveda": "18",
    "Homeopathy": "19",
    "Cancer": "20",
    "Physiotherapist": "21",
    "Nephrologist": "22",
    "Trichologist": "23",
  };

  @override
  void initState() {
    super.initState();

    print("🚀 CONNECTING SCREEN INITIALIZED");
    print("📊 Token Length: ${widget.token.length}");
    print("📊 Speciality: ${widget.speciality}");
    print("📊 Session ID: ${widget.sessionId}");
    print("📊 Timestamp: ${DateTime.now().toIso8601String()}");

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    // Start a timer to change the quote every 4 seconds
    Timer.periodic(const Duration(seconds: 4), (timer) {
      if (mounted) {
        setState(() {
          _quoteIndex = (_quoteIndex + 1) % quotes.length;
        });
      }
    });

    _initializeConsultation();

    // Start elapsed time counter
    _startSearchTimer();
  }

  // Start the search timer (100 seconds)
  void _startSearchTimer() {
    _elapsedSeconds = 0;
    _isSearchTimerActive = true;

    // Cancel any existing timer
    _elapsedTimer?.cancel();

    // Create a new timer that fires every second
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _elapsedSeconds++;

          // If we reach max wait time, show expired UI and cancel timer
          if (_elapsedSeconds >= _maxWaitTime) {
            _handleExpiredStatus();
            timer.cancel();
            _isSearchTimerActive = false;
          }
        });
      }
    });

    print("⏱️ SEARCH TIMER STARTED: $_maxWaitTime seconds maximum");
  }

  // Combined initialization function
  Future<void> _initializeConsultation() async {
    print("🏁 CONSULTATION INITIALIZATION STARTED");
    print("📊 Debug Data: $_debugData");

    await _getCurrentLocation();
    await _printFCMToken();
    await _sendFCMTokenToBackend();
    await _getSessionId();

    // Start periodic status check timer
    statusCheckTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (sessionId != null && sessionId!.isNotEmpty) {
        _checkConsultationStatus(sessionId!);
      }
    });
  }

  // Function to check consultation status
  Future<void> _checkConsultationStatus(String sessionId) async {
    _debugData['status_check_count'] =
        (_debugData['status_check_count'] ?? 0) + 1;

    if (sessionId.isEmpty) {
      print("❌ STATUS CHECK ERROR: Empty session ID");
      print("📊 Debug Data: $_debugData");
      return;
    }

    try {
      print("📋 STATUS CHECK REQUEST");
      print("📊 Session ID: $sessionId");
      print("📊 Check Count: ${_debugData['status_check_count']}");
      print(
          "📊 URL: $baseapi/patient/request_consultation_status?session_id=$sessionId");

      var response = await http.get(
        Uri.parse(
            "$baseapi/patient/request_consultation_status?session_id=$sessionId"),
        headers: {
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      print("📊 STATUS CHECK RESPONSE: ${response.statusCode}");
      print("📊 STATUS RESPONSE BODY: ${response.body}");

      if (response.statusCode == 200) {
        var jsonResponse = jsonDecode(response.body);

        if (jsonResponse.containsKey('status')) {
          String status = jsonResponse['status'];
          _debugData['last_status'] = status;

          print("📊 STATUS UPDATE: $status");
          print("📊 Has Meeting ID: ${jsonResponse.containsKey('meeting_id')}");
          print(
              "📊 Has Doctor Details: ${jsonResponse.containsKey('accepted_doctor_id')}");
          print("📊 Response Keys: ${jsonResponse.keys.toList()}");

          switch (status) {
            case "pending":
              if (jsonResponse.containsKey('time_remaining_seconds')) {
                int timeRemaining = jsonResponse['time_remaining_seconds'] ?? 0;

                // Check if time remaining is 0 or less
                if (timeRemaining <= 0) {
                  // Session expired due to timeout
                  await _handleExpiredStatus();
                } else {
                  if (mounted) {
                    setState(() {
                      errorMessage =
                          "Session: $status\nTime remaining: $timeRemaining seconds";
                    });
                  }
                }
              } else {
                if (mounted) {
                  setState(() {
                    errorMessage = "Status: $status";
                  });
                }
              }
              break;

            case "accepted":
              await _handleAcceptedStatus(jsonResponse, sessionId);
              break;

            case "expired":
              await _handleExpiredStatus();
              break;

            case "cancelled":
              await _handleCancelledStatus();
              break;

            default:
              print("❓ UNKNOWN STATUS: $status");
              print("📊 Response: $jsonResponse");
              if (mounted) {
                setState(() {
                  errorMessage = "Status: $status";
                });
              }
          }
        }
      } else {
        print("❌ STATUS CHECK HTTP ERROR: ${response.statusCode}");
        print("❌ STATUS CHECK RESPONSE: ${response.body}");
      }
    } catch (e) {
      print("❌ STATUS CHECK EXCEPTION: $e");
      print("📊 SESSION ID: $sessionId");
      print("📊 Debug Data: $_debugData");
    }
  }

  Future<void> _handleAcceptedStatus(
      Map<String, dynamic> jsonResponse, String sessionId) async {
    if (jsonResponse.containsKey('meeting_id') &&
        jsonResponse.containsKey('accepted_doctor_id') &&
        jsonResponse.containsKey('patient_id')) {
      var userBox = await Hive.openBox('userBox');
      int? savedPatientId = userBox.get('patientId');
      int responsePatientId = jsonResponse['patient_id'];

      print("✅ CALL ACCEPTED - Validating patient ID");
      print("📊 Saved Patient ID: $savedPatientId");
      print("📊 Response Patient ID: $responsePatientId");
      print("📊 Meeting ID: ${jsonResponse['meeting_id']}");
      print("📊 Doctor ID: ${jsonResponse['accepted_doctor_id']}");

      if (savedPatientId != null && savedPatientId == responsePatientId) {
        meetingId = jsonResponse['meeting_id'];

        SharedPreferences prefs = await SharedPreferences.getInstance();
        var doctor = jsonResponse['doctor_details'];
        await prefs.setString('doctor_name', doctor['full_name']);
        await prefs.setString('doctor_qualification', doctor['qualification']);
        await prefs.setString('meeting_id', meetingId!);

        statusCheckTimer?.cancel();

        print("🚀 NAVIGATING TO CALL");
        print("📊 Meeting ID: $meetingId");
        print("📊 Patient ID: $savedPatientId");
        print("📊 Doctor Name: ${doctor['full_name']}");
        print("📊 Session ID: $sessionId");

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => CallPage(
                callID: meetingId!,
                userID: savedPatientId.toString(),
                userName: doctor['full_name'],
                token: widget.token,
                id: meetingId!,
                localUserId: savedPatientId.toString(),
                sessionid: sessionId ?? '',
              ),
            ),
          );
        }
      } else {
        print("❌ PATIENT ID MISMATCH - Security Issue");
        print("📊 Saved ID: $savedPatientId");
        print("📊 Response ID: $responsePatientId");

        if (mounted) {
          setState(() {
            errorMessage = "Authentication error. Please try again.";
          });
        }
      }
    }
  }

  Future<void> _handleExpiredStatus() async {
    isExpired = true;
    statusCheckTimer?.cancel();

    print("⏰ SESSION EXPIRED");
    print("📊 Debug Data: $_debugData");

    if (mounted) {
      setState(() {
        errorMessage = "Session expired";
      });
      // Don't show the expired dialog immediately - UI will update to show Wait/Support buttons
    }
  }

  Future<void> _handleCancelledStatus() async {
    statusCheckTimer?.cancel();

    print("❌ SESSION CANCELLED");
    print("📊 Debug Data: $_debugData");

    if (mounted) {
      setState(() {
        errorMessage = "Consultation cancelled";
      });
      _showCancelledDialog();
    }
  }

  // New method to retry consultation request
  Future<bool> _retryConsultationRequest() async {
    try {
      if (sessionId == null || sessionId!.isEmpty) {
        print("[RETRY CONSULTATION ERROR] No session ID available");
        return false;
      }

      // Get current location first
      Position position = await _geolocator.getCurrentPosition();

      print("[RETRY CONSULTATION] Calling retry API for session: $sessionId");

      var request = http.MultipartRequest(
        'POST',
        Uri.parse("$baseapi/patient/retry_consultation_request"),
      );

      // Add form-data fields as specified
      request.fields['session_id'] = sessionId!;
      request.fields['latitude'] = position.latitude.toString();
      request.fields['longitude'] = position.longitude.toString();

      request.headers['Authorization'] = 'Bearer ${widget.token}';

      print("[RETRY CONSULTATION] Sending request:");
      print("Session ID: $sessionId");
      print("Latitude: ${position.latitude}");
      print("Longitude: ${position.longitude}");

      var response = await request.send();
      var responseData = await response.stream.bytesToString();

      print("[RETRY CONSULTATION RESPONSE] Status: ${response.statusCode}");
      print("[RETRY CONSULTATION RESPONSE] Body: $responseData");

      if (response.statusCode == 200) {
        print("[RETRY CONSULTATION SUCCESS] Consultation retry successful");
        return true;
      } else {
        print(
            "[RETRY CONSULTATION ERROR] Failed with status: ${response.statusCode}");
        return false;
      }
    } catch (e) {
      print("[RETRY CONSULTATION CRITICAL ERROR] $e");
      return false;
    }
  }

  void _handleWaitButtonClick() async {
    if (isWaitingForResponse) {
      return; // Prevent multiple clicks while processing
    }

    setState(() {
      isWaitingForResponse = true;
      errorMessage = "Please wait...";
    });

    try {
      // Call the retry consultation API
      bool retrySuccess = await _retryConsultationRequest();

      if (retrySuccess) {
        setState(() {
          isExpired = false; // Hide expired UI and show searching UI
          isWaitingForResponse = false;
          errorMessage = ""; // Clear any error messages
        });

        // Resume status checking with existing session
        if (sessionId != null && sessionId!.isNotEmpty) {
          // Cancel existing timer first
          statusCheckTimer?.cancel();

          print(
              "[WAIT BUTTON] Restarting status check timer for session: $sessionId");

          // Restart the status check timer
          statusCheckTimer =
              Timer.periodic(const Duration(seconds: 3), (timer) {
            if (sessionId != null && sessionId!.isNotEmpty && mounted) {
              print("[TIMER] Checking status for session: $sessionId");
              _checkConsultationStatus(sessionId!);
            } else {
              print(
                  "[TIMER] Canceling timer - session invalid or widget disposed");
              timer.cancel();
            }
          });

          // Also check status immediately
          _checkConsultationStatus(sessionId!);
        }
      } else {
        setState(() {
          isWaitingForResponse = false;
          errorMessage = "Failed to retry consultation. Please try again.";
        });

        // Clear error message after 3 seconds
        Timer(const Duration(seconds: 3), () {
          if (mounted) {
            setState(() {
              errorMessage = "";
            });
          }
        });
      }
    } catch (e) {
      print("[RETRY CONSULTATION ERROR] $e");
      setState(() {
        isWaitingForResponse = false;
        errorMessage = "Something went wrong. Please try again.";
      });

      // Clear error message after 3 seconds
      Timer(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() {
            errorMessage = "";
          });
        }
      });
    }
  }

  // Navigate to support
  void _navigateToSupport() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            SupportScreen(token: widget.token, sessionid: sessionId ?? ''),
      ),
    );
  }

  Future<void> _getSessionId() async {
    _debugData['session_attempts'] = (_debugData['session_attempts'] ?? 0) + 1;

    if (widget.sessionId.isNotEmpty) {
      sessionId = widget.sessionId;
      print("📋 SESSION ID PROVIDED: $sessionId");
      print("📊 Attempts: ${_debugData['session_attempts']}");
      await _requestConsultation();
    } else {
      print("❌ SESSION ID MISSING");
      print("📊 Attempts: ${_debugData['session_attempts']}");
      await _requestConsultation();
    }
  }

  Future<void> _requestConsultation() async {
    try {
      String mappedSpecialityId = widget.speciality;

      print("✅ AUTH TOKEN:============ ${widget.token}");
      print("✅ TOKEN LENGTH: ${widget.token.length}");

      // Get location data
      Position? position;
      try {
        position = await _geolocator.getCurrentPosition();
        print("📍 LOCATION: ${position.latitude}, ${position.longitude}");
      } catch (e) {
        print("⚠️ LOCATION ERROR: $e");
      }

      // Get enterprise_id from shared preferences
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String enterpriseId = prefs.getString('enterprise_id') ?? '5';

      // Create form data request
      var request = http.MultipartRequest(
        'POST',
        Uri.parse("$baseapi/patient/request_consultation"),
      );

      // Add headers
      request.headers.addAll({
        'Authorization': 'Bearer ${widget.token}',
      });

      // Add form fields with proper data types
      request.fields['session_id'] = sessionId!;
      request.fields['enterprise_id'] = enterpriseId;

      if (position != null) {
        request.fields['latitude'] = position.latitude.toString();
        request.fields['longitude'] = position.longitude.toString();
      }

      print("📤 REQUEST BODY: ${request.fields}");
      print("🔶 API URL: $baseapi/patient/request_consultation");
      print("📊 Original Speciality: ${widget.speciality}");
      print("📊 Mapped Speciality ID: $mappedSpecialityId");
      print(
          "📊 Has Existing Session: ${sessionId != null && sessionId!.isNotEmpty}");
      print("📊 Enterprise ID: $enterpriseId");

      // Send the request
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      print("📥 RESPONSE STATUS: ${response.statusCode}");
      print("📥 RESPONSE BODY: ${response.body}");

      // Handle response as before
      if (response.statusCode == 200) {
        var jsonResponse = jsonDecode(response.body);
        print("✅ PARSED RESPONSE: ${jsonEncode(jsonResponse)}");

        if (jsonResponse.containsKey('session_id')) {
          sessionId = jsonResponse['session_id'].toString();
          print("🎯 SESSION ID RECEIVED: $sessionId");
        }
      } else {
        // Error handling
        print("❌ CONSULTATION REQUEST FAILED: ${response.statusCode}");
        print("❌ ERROR RESPONSE: ${response.body}");

        if (mounted) {
          setState(() {
            errorMessage = "Failed to request consultation";
          });
        }
      }
    } catch (e) {
      // Exception handling
      print("❌❌ EXCEPTION DURING CONSULTATION REQUEST: $e");

      if (mounted) {
        setState(() {
          errorMessage = "Error requesting consultation: $e";
        });
      }
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      // First check if location services are enabled at all
      bool serviceEnabled = await _geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('Location services are disabled.');
        return; // Exit early without attempting to access location
      }

      // Then check for permissions
      LocationPermission permission = await _geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await _geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          print('Location permissions are denied');
          return; // Exit early
        }
      }

      if (permission == LocationPermission.deniedForever) {
        print('Location permissions are permanently denied');
        return; // Exit early
      }

      Position position = await _geolocator.getCurrentPosition();
      print('Location: ${position.latitude}, ${position.longitude}');
    } catch (e) {
      print('Error getting location: $e');
    }
  }

  Future<void> _printFCMToken() async {
    try {
      String? token = await FirebaseMessaging.instance.getToken();
      print("FCM Token: $token");
    } catch (e) {
      print("Error getting FCM token: $e");
    }
  }

  Future<void> _sendFCMTokenToBackend() async {
    try {
      String? fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken != null) {
        var response = await http.post(
          Uri.parse("$baseapi/patient/store_fcm_token"),
          headers: {
            'Authorization': 'Bearer ${widget.token}',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'fcm_token': fcmToken}),
        );

        if (response.statusCode == 200) {
          print("FCM token sent successfully");
        } else {
          print("Failed to send FCM token: ${response.statusCode}");
        }
      }
    } catch (e) {
      print("Error sending FCM token: $e");
    }
  }

  void _showCancelledDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Consultation Cancelled"),
          content: const Text("The consultation has been cancelled."),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (context) =>
                          const ImageCarousel(reportUrl: 'xyz')),
                );
              },
              child: const Text("OK"),
            ),
          ],
        );
      },
    );
  }

  // UI for when session is expired with loading state
  Widget _buildExpiredUI(double screenWidth, double screenHeight) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.timer_off,
            size: 80,
            color: Colors.red,
          ),
          const SizedBox(height: 20),
          const Text(
            "Session Expired",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Text(
              "We apologize for the delay.\nWould you like to wait a little longer or connect with our support team for assistance?",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ),
          const SizedBox(height: 40),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Wait button with loading state
              ElevatedButton(
                onPressed: isWaitingForResponse ? null : _handleWaitButtonClick,
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  backgroundColor:
                      isWaitingForResponse ? Colors.grey : Colors.blue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: isWaitingForResponse
                    ? const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                          SizedBox(width: 8),
                          Text(
                            "Please wait...",
                            style: TextStyle(fontSize: 16, color: Colors.white),
                          ),
                        ],
                      )
                    : const Text(
                        "Wait",
                        style: TextStyle(fontSize: 16, color: Colors.white),
                      ),
              ),
              const SizedBox(width: 20),
              ElevatedButton(
                onPressed: isWaitingForResponse ? null : _navigateToSupport,
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  backgroundColor:
                      isWaitingForResponse ? Colors.grey : Colors.green,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  "Connect to Support",
                  style: TextStyle(fontSize: 16, color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    statusCheckTimer?.cancel();
    _elapsedTimer?.cancel(); // Cancel the elapsed timer
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            // Show different UI based on status
            if (isExpired)
              // Expired status UI with Wait and Support buttons
              _buildExpiredUI(screenWidth, screenHeight)
            else
              // Default original UI
              Column(
                children: [
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Animated doctor icon
                          AnimatedBuilder(
                            animation: _controller,
                            builder: (context, child) {
                              return Transform.rotate(
                                angle: _controller.value * 2 * pi,
                                child: Container(
                                  width: 120,
                                  height: 120,
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade50,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.blue.shade200,
                                      width: 3,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.medical_services,
                                    size: 60,
                                    color: Colors.blue.shade600,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 40),

                          // Quote text
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 40),
                            child: Text(
                              quotes[_quoteIndex],
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                color: Colors.black87,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Status message
                          if (errorMessage.isNotEmpty)
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 40),
                              child: Text(
                                errorMessage,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade600,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),

                          const SizedBox(height: 40),

                          // Loading indicator
                          CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.blue.shade600),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Bottom cancel button
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          print("❌ USER CANCELLED CONSULTATION");
                          print("📊 Debug Data: $_debugData");
                          statusCheckTimer?.cancel();
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                                builder: (context) =>
                                    const ImageCarousel(reportUrl: 'xyz')),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey.shade300,
                          foregroundColor: Colors.black87,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          "Cancel",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

            // Simple debug info display (only in debug mode)
            if (!const bool.fromEnvironment('dart.vm.product'))
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Stage: ${_debugData['last_status'] ?? 'unknown'}\nChecks: ${_debugData['status_check_count'] ?? 0}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Support Screen widget
class SupportScreen extends StatefulWidget {
  final String token;
  final String sessionid;

  const SupportScreen(
      {super.key, required this.token, required this.sessionid});

  @override
  _SupportScreenState createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  int _secondsRemaining = 7;
  late Timer _timer;

  @override
  void initState() {
    super.initState();

    // Start countdown timer
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        _timer.cancel();
        // Navigate to ImageCarousel
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const ImageCarousel(reportUrl: 'xyz'),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String sid = widget.sessionid;
    return Scaffold(
      appBar: AppBar(
        title: Text("Session Id: $sid"),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.support_agent, size: 80, color: Colors.blue),
            const SizedBox(height: 20),
            const Text(
              "Our support team is here to help",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 30),
              child: Text(
                "Please contact our support team for assistance with your consultation",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.timer, color: Color(0xFF204496)),
                  const SizedBox(width: 8),
                  Text(
                    "Redirecting to home in $_secondsRemaining seconds",
                    style: const TextStyle(fontSize: 16, color: Colors.blue),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
