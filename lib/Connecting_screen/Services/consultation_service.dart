// import 'dart:async';
// import 'dart:convert';
// import 'package:geolocator/geolocator.dart';
// import 'package:hive/hive.dart';
// import 'package:http/http.dart' as http;
// import 'package:shared_preferences/shared_preferences.dart';
//
// import '../../ApiServices/base_api.dart';
// import '../../Connecting_screen/ConnectingScreen.dart';
//
// enum ConsultationStatus { pending, accepted, expired, cancelled, unknown }
//
// class ConsultationStatusData {
//   final ConsultationStatus status;
//   final String? meetingId;
//   final int? timeRemaining;
//   final Map<String, dynamic>? doctorDetails;
//   final int? patientId;
//
//   ConsultationStatusData({
//     required this.status,
//     this.meetingId,
//     this.timeRemaining,
//     this.doctorDetails,
//     this.patientId,
//   });
// }
//
// class ConsultationService {
//   static final ConsultationService _instance = ConsultationService._internal();
//   factory ConsultationService() => _instance;
//   ConsultationService._internal();
//
//   Timer? _statusCheckTimer;
//   String? _currentSessionId;
//   StreamController<ConsultationStatusData> _statusController =
//       StreamController<ConsultationStatusData>.broadcast();
//   StreamController<String> _errorController =
//       StreamController<String>.broadcast();
//
//   Stream<ConsultationStatusData> get statusStream => _statusController.stream;
//   Stream<String> get errorStream => _errorController.stream;
//
//   // Debug tracking
//   final Map<String, dynamic> _debugData = {
//     'initialization_time': DateTime.now().toIso8601String(),
//     'session_attempts': 0,
//     'status_check_count': 0,
//     'last_status': 'initializing',
//   };
//   Future<void> initializeNewConsultation({
//     required String token,
//     required String speciality,
//     String? sessionId,
//   }) async {
//     print("STARTING FRESH CONSULTATION SESSION");
//
//     // Stop any existing monitoring
//     stopMonitoring();
//
//     // Clear previous session data
//     _currentSessionId = null;
//
//     // Reset debug data for new session
//     _debugData.clear();
//     _debugData['initialization_time'] = DateTime.now().toIso8601String();
//     _debugData['session_attempts'] = 0;
//     _debugData['status_check_count'] = 0;
//     _debugData['last_status'] = 'initializing_fresh';
//
//     try {
//       await _setupLocation();
//       // await _setupFCMToken(token);
//
//       // Use provided session ID or generate new one
//       if (sessionId?.isNotEmpty == true) {
//         _currentSessionId = sessionId;
//       } else {
//         _currentSessionId = DateTime.now().millisecondsSinceEpoch.toString();
//       }
//
//       print("NEW SESSION ID: $_currentSessionId");
//
//       // Make fresh consultation request
//       await _requestConsultation(token, speciality);
//
//       // Start monitoring for new session
//       _startStatusMonitoring(token);
//
//       print("FRESH CONSULTATION INITIALIZED SUCCESSFULLY");
//     } catch (e) {
//       print("FRESH CONSULTATION INITIALIZATION FAILED: $e");
//       _errorController.add("Failed to initialize fresh consultation: $e");
//       rethrow;
//     }
//   }
//
//   void _initializeStreams() {
//     _statusController?.close();
//     _errorController?.close();
//
//     _statusController = StreamController<ConsultationStatusData>.broadcast();
//     _errorController = StreamController<String>.broadcast();
//   }
//
//   Future<void> initializeConsultation({
//     required String token,
//     required String speciality,
//     String? sessionId,
//   }) async {
//     _initializeStreams();
//     print("🏁 CONSULTATION INITIALIZATION STARTED");
//
//     try {
//       await _setupLocation();
//       // await _setupFCMToken(token);
//
//       if (sessionId?.isNotEmpty == true) {
//         _currentSessionId = sessionId;
//         print("📋 SESSION ID PROVIDED: $_currentSessionId");
//       }
//
//       await _requestConsultation(token, speciality);
//       _startStatusMonitoring(token);
//     } catch (e) {
//       print("❌ INITIALIZATION ERROR: $e");
//       _errorController.add("Failed to initialize consultation: $e");
//     }
//   }
//
//   Future<void> _setupLocation() async {
//     try {
//       final geolocator = GeolocatorPlatform.instance;
//
//       bool serviceEnabled = await geolocator.isLocationServiceEnabled();
//       if (!serviceEnabled) {
//         print('⚠️ Location services are disabled.');
//         return;
//       }
//
//       LocationPermission permission = await geolocator.checkPermission();
//       if (permission == LocationPermission.denied) {
//         permission = await geolocator.requestPermission();
//         if (permission == LocationPermission.denied) {
//           print('⚠️ Location permissions are denied');
//           return;
//         }
//       }
//
//       if (permission == LocationPermission.deniedForever) {
//         print('⚠️ Location permissions are permanently denied');
//         return;
//       }
//
//       Position position = await geolocator.getCurrentPosition();
//       print('📍 LOCATION: ${position.latitude}, ${position.longitude}');
//     } catch (e) {
//       print('⚠️ LOCATION ERROR: $e');
//     }
//   }
//
//
//
//   Future<void> _requestConsultation(String token, String speciality) async {
//     try {
//       _debugData['session_attempts'] =
//           (_debugData['session_attempts'] ?? 0) + 1;
//
//       print("📤 REQUESTING CONSULTATION");
//       print("✅ TOKEN LENGTH: ${token.length}");
//
//       // Get location
//       Position? position;
//       try {
//         position = await GeolocatorPlatform.instance.getCurrentPosition();
//       } catch (e) {
//         print("⚠️ Could not get location: $e");
//       }
//
//       // Get enterprise_id
//       SharedPreferences prefs = await SharedPreferences.getInstance();
//       String enterpriseId = prefs.getString('enterprise_id') ?? '5';
//
//       // Generate session ID if not provided
//       if (_currentSessionId?.isEmpty ?? true) {
//         _currentSessionId = DateTime.now().millisecondsSinceEpoch.toString();
//       }
//
//       var request = http.MultipartRequest(
//         'POST',
//         Uri.parse("$baseapi/patient/request_consultation"),
//       );
//
//       request.headers.addAll({
//         'Authorization': 'Bearer $token',
//       });
//
//       request.fields['session_id'] = _currentSessionId!;
//       request.fields['enterprise_id'] = enterpriseId;
//
//       if (position != null) {
//         request.fields['latitude'] = position.latitude.toString();
//         request.fields['longitude'] = position.longitude.toString();
//       }
//
//       print("📤 REQUEST FIELDS: ${request.fields}");
//
//       var streamedResponse = await request.send();
//       var response = await http.Response.fromStream(streamedResponse);
//
//       print("📥 RESPONSE STATUS: ${response.statusCode}");
//       print("📥 RESPONSE BODY: ${response.body}");
//
//       if (response.statusCode == 200) {
//         var jsonResponse = jsonDecode(response.body);
//
//         if (jsonResponse.containsKey('session_id')) {
//           _currentSessionId = jsonResponse['session_id'].toString();
//           print("🎯 SESSION ID CONFIRMED: $_currentSessionId");
//         }
//       } else {
//         throw Exception("HTTP ${response.statusCode}: ${response.body}");
//       }
//     } catch (e) {
//       print("❌ CONSULTATION REQUEST ERROR: $e");
//       _errorController.add("Failed to request consultation: $e");
//       rethrow;
//     }
//   }
//
//   void _startStatusMonitoring(String token) {
//     if (_currentSessionId?.isEmpty ?? true) {
//       print("❌ Cannot start monitoring: No session ID");
//       return;
//     }
//
//     print("🔄 STARTING STATUS MONITORING");
//
//     _statusCheckTimer?.cancel();
//     _statusCheckTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
//       _checkConsultationStatus(token);
//     });
//   }
//
//   Future<void> _checkConsultationStatus(String token) async {
//     if (_currentSessionId?.isEmpty ?? true) return;
//
//     try {
//       _debugData['status_check_count'] =
//           (_debugData['status_check_count'] ?? 0) + 1;
//       print("📋 STATUS CHECK: ${_debugData['status_check_count']}");
//
//       var response = await http.get(
//         Uri.parse(
//             "$baseapi/patient/request_consultation_status?session_id=$_currentSessionId"),
//         headers: {'Authorization': 'Bearer $token'},
//       );
//
//       if (response.statusCode != 200) {
//         print("❌ STATUS CHECK HTTP ERROR: ${response.statusCode}");
//         return;
//       }
//
//       var jsonResponse = jsonDecode(response.body);
//       print("📊 STATUS RESPONSE: ${jsonResponse['status']}");
//
//       if (jsonResponse.containsKey('status')) {
//         String statusString = jsonResponse['status'];
//         _debugData['last_status'] = statusString;
//
//         ConsultationStatus status = _parseStatus(statusString);
//
//         var statusData = ConsultationStatusData(
//           status: status,
//           meetingId: jsonResponse['meeting_id'],
//           timeRemaining: jsonResponse['time_remaining_seconds'],
//           doctorDetails: jsonResponse['doctor_details'],
//           patientId: jsonResponse['patient_id'],
//         );
//
//         print("📤 EMITTING STATUS TO UI: $status");
//
//         // ALWAYS emit status to UI first
//         if (!_statusController.isClosed) {
//           _statusController.add(statusData);
//           print("✅ STATUS EMITTED TO UI SUCCESSFULLY");
//         } else {
//           print("❌ STATUS CONTROLLER IS CLOSED!");
//         }
//
//         // Handle backend-specific actions AFTER emitting to UI
//         switch (status) {
//           case ConsultationStatus.accepted:
//             print("🎯 PROCESSING ACCEPTED STATUS");
//             await _handleAcceptedStatusBackend(jsonResponse);
//             break;
//           case ConsultationStatus.expired:
//           case ConsultationStatus.cancelled:
//             print("🛑 STOPPING MONITORING FOR STATUS: $status");
//             stopMonitoring();
//             break;
//           default:
//             break;
//         }
//       }
//     } catch (e) {
//       print("❌ STATUS CHECK ERROR: $e");
//     }
//   }
//
//   ConsultationStatus _parseStatus(String status) {
//     switch (status.toLowerCase()) {
//       case 'pending':
//         return ConsultationStatus.pending;
//       case 'accepted':
//         return ConsultationStatus.accepted;
//       case 'expired':
//         return ConsultationStatus.expired;
//       case 'cancelled':
//         return ConsultationStatus.cancelled;
//       default:
//         return ConsultationStatus.unknown;
//     }
//   }
//
//   Future<void> _handleAcceptedStatusBackend(
//       Map<String, dynamic> response) async {
//     if (!response.containsKey('meeting_id') ||
//         !response.containsKey('accepted_doctor_id') ||
//         !response.containsKey('patient_id')) {
//       return;
//     }
//
//     try {
//       var userBox = await Hive.openBox('userBox');
//       int? savedPatientId = userBox.get('patientId');
//       int responsePatientId = response['patient_id'];
//
//       print("✅ VALIDATING PATIENT ID");
//       print("📊 Saved: $savedPatientId, Response: $responsePatientId");
//
//       if (savedPatientId == responsePatientId) {
//         // Store doctor details
//         SharedPreferences prefs = await SharedPreferences.getInstance();
//         var doctor = response['doctor_details'];
//
//         await prefs.setString('doctor_name', doctor['full_name']);
//         await prefs.setString('doctor_qualification', doctor['qualification']);
//         await prefs.setString('meeting_id', response['meeting_id']);
//
//         stopMonitoring();
//         print("🚀 CALL READY - Meeting ID: ${response['meeting_id']}");
//         var statusData = ConsultationStatusData(
//           status: ConsultationStatus.accepted,
//           meetingId: response['meeting_id'],
//           timeRemaining: response['time_remaining_seconds'],
//           doctorDetails: response['doctor_details'],
//           patientId: response['patient_id'],
//         );
//         if (!_statusController.isClosed) {
//           _statusController.add(statusData);
//         }
//
//         // Stop monitoring after emitting the status
//         stopMonitoring();
//       } else {
//         print("❌ PATIENT ID MISMATCH - Security Issue");
//         _errorController.add("Authentication error. Please try again.");
//       }
//     } catch (e) {
//       print("❌ ERROR HANDLING ACCEPTED STATUS: $e");
//       _errorController.add("Error processing call acceptance: $e");
//     }
//   }
//
//   //
//   // Future<void> _handleAcceptedStatusBackend(
//   //     Map<String, dynamic> response) async {
//   //   if (!response.containsKey('meeting_id') ||
//   //       !response.containsKey('accepted_doctor_id') ||
//   //       !response.containsKey('patient_id')) {
//   //     print("❌ Invalid response: Missing required keys");
//   //     return;
//   //   }
//   //
//   //   try {
//   //     var userBox = await Hive.openBox('userBox');
//   //     int? savedPatientId = userBox.get('patientId');
//   //     int responsePatientId = response['patient_id'];
//   //
//   //     print("✅ VALIDATING PATIENT ID");
//   //     print("📊 Saved: $savedPatientId, Response: $responsePatientId");
//   //
//   //     if (savedPatientId != responsePatientId) {
//   //       print("❌ PATIENT ID MISMATCH - Security Issue");
//   //       _errorController.add("Authentication error. Please try again.");
//   //       return;
//   //     }
//   //
//   //     // ✅ Store doctor details
//   //     SharedPreferences prefs = await SharedPreferences.getInstance();
//   //     var doctor = response['doctor_details'] ?? {};
//   //     await prefs.setString('doctor_name', doctor['full_name'] ?? 'Doctor');
//   //     await prefs.setString(
//   //         'doctor_qualification', doctor['qualification'] ?? '');
//   //     await prefs.setString('meeting_id', response['meeting_id']);
//   //
//   //     // ✅ Prepare status data
//   //     var statusData = ConsultationStatusData(
//   //       status: ConsultationStatus.accepted,
//   //       meetingId: response['meeting_id'],
//   //       timeRemaining: response['time_remaining_seconds'],
//   //       doctorDetails: doctor,
//   //       patientId: response['patient_id'],
//   //     );
//   //
//   //     if (!_statusController.isClosed) {
//   //       _statusController.add(statusData);
//   //     }
//   //
//   //     // ✅ Stop monitoring (only once)
//   //     stopMonitoring();
//   //
//   //     print("🚀 CALL READY - Meeting ID: ${response['meeting_id']}");
//   //
//   //     // ✅ Directly navigate using existing function
//   //     await _handleCallAccepted(statusData);
//   //
//   //   } catch (e, stack) {
//   //     print("❌ ERROR HANDLING ACCEPTED STATUS: $e");
//   //     print(stack);
//   //     _errorController.add("Error processing call acceptance: $e");
//   //   }
//   // }
//
//   void stopMonitoring() {
//     print("🛑 STOPPING STATUS MONITORING");
//     _statusCheckTimer?.cancel();
//     _statusCheckTimer = null;
//   }
//
//   void dispose() {
//     stopMonitoring();
//     _statusController.close();
//     _errorController.close();
//   }
//
//   Future<void> restartStatusMonitoring(String token) async {
//     if (_currentSessionId?.isEmpty ?? true) {
//       print("Cannot restart monitoring: No session ID");
//       _errorController.add("No active session to restart");
//       return;
//     }
//
//     print("RESTARTING CONSULTATION MONITORING");
//     print("Session ID: $_currentSessionId");
//
//     // Stop current monitoring
//     stopMonitoring();
//
//     // Reset debug counters but keep session info
//     _debugData['status_check_count'] = 0;
//     _debugData['last_status'] = 'restarting';
//     _debugData['restart_time'] = DateTime.now().toIso8601String();
//     _debugData['restart_count'] = (_debugData['restart_count'] ?? 0) + 1;
//
//     // Start monitoring again with existing session
//     _startStatusMonitoring(token);
//
//     print("MONITORING RESTARTED FOR SESSION: $_currentSessionId");
//   }
//
//   /// Extended status monitoring method with public access
//   void startStatusMonitoring(String token) {
//     _startStatusMonitoring(token);
//   }
//
//   /// Clears any error states (useful when restarting)
//   void clearErrorStates() {
//     // This doesn't add to streams, just resets internal error tracking
//     _debugData['last_error_cleared'] = DateTime.now().toIso8601String();
//     print("Error states cleared");
//   }
//
//   /// Get current session status for debugging
//   Map<String, dynamic> getCurrentStatus() {
//     return {
//       'session_id': _currentSessionId,
//       'has_active_timer': _statusCheckTimer?.isActive ?? false,
//       'debug_data': Map.from(_debugData),
//       'streams_active': {
//         'status_stream': !_statusController.isClosed,
//         'error_stream': !_errorController.isClosed,
//       }
//     };
//   }
//
//   // Make the _startStatusMonitoring method public if it's not already
//   // Remove the underscore if needed, or add this public wrapper:
//   void startMonitoring(String token) {
//     _startStatusMonitoring(token);
//   }
//
//   /// Force a single status check (useful for immediate verification)
//   Future<void> forceStatusCheck(String token) async {
//     if (_currentSessionId?.isEmpty ?? true) {
//       print("Cannot force status check: No session ID");
//       return;
//     }
//
//     print("FORCING IMMEDIATE STATUS CHECK");
//     await _checkConsultationStatus(token);
//   }
//
//   String? get currentSessionId => _currentSessionId;
//   Map<String, dynamic> get debugData => Map.from(_debugData);
// }
