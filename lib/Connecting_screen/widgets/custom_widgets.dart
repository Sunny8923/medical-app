// import 'dart:async';
// import 'package:PatientTabletApp/Connecting_screen/ConnectingScreen.dart';
// import 'package:PatientTabletApp/Connecting_screen/Services/consultation_service.dart';
// import 'package:flutter/material.dart';

// class ConsultationScreen extends StatefulWidget {
//   final String token;
//   final String speciality;
//   final String sessionId;

//   const ConsultationScreen({
//     Key? key,
//     required this.token,
//     required this.speciality,
//     required this.sessionId,
//   }) : super(key: key);

//   @override
//   _ConsultationScreenState createState() => _ConsultationScreenState();
// }

// class _ConsultationScreenState extends State<ConsultationScreen> {
//   // Your existing consultation service
//   // final ConsultationService _consultationService = ConsultationService();
  
//   bool _isInitializing = false;

//   Future<void> _initializeConsultation() async {
//     print("🚀 CONNECTING SCREEN INITIALIZED");
//     print("📊 Token Length: ${widget.token.length}");
//     print("📊 Speciality: ${widget.speciality}");
//     print("📊 Session ID: ${widget.sessionId}");

//     setState(() {
//       _isInitializing = true;
//     });

//     try {
//       // Add timeout to the consultation initialization
//       await Future.any([
//         ConnectingScreen._initializeConsultation(
//           token: widget.token,
//           speciality: widget.speciality,
//           sessionId: widget.sessionId,
//         ),
//         Future.delayed(
//           const Duration(seconds: 15),
//           () => throw TimeoutException('Connection timeout', const Duration(seconds: 15)),
//         ),
//       ]);

//       setState(() {
//         _isInitializing = false;
//       });
      
//       print("✅ CONSULTATION INITIALIZED SUCCESSFULLY");

//     } on TimeoutException catch (e) {
//       print("⏰ CONSULTATION TIMEOUT: $e");
//       setState(() {
//         _isInitializing = false;
//       });
//       _showRefundDialog();
      
//     } catch (e) {
//       print("❌ INITIALIZATION FAILED: $e");
//       setState(() {
//         _isInitializing = false;
//       });
//       _handleError("Failed to start consultation: $e");
//     }
//   }

//   void _showRefundDialog() {
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (BuildContext context) {
//         return RefundDialog(
//           sessionId: widget.sessionId,
//           token: widget.token,
//           onRefundSuccess: () {
//             Navigator.of(context).pop(); // Close dialog
//             Navigator.of(context).pop(); // Go back to previous screen
//           },
//           onRefundFailed: (error) {
//             Navigator.of(context).pop(); // Close dialog
//             _handleError("Refund failed: $error");
//           },
//         );
//       },
//     );
//   }

//   void _handleError(String error) {
//     // Your existing error handling logic
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(error),
//         backgroundColor: Colors.red,
//         duration: const Duration(seconds: 5),
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Consultation'),
//       ),
//       body: _isInitializing
//           ? const Center(
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   CircularProgressIndicator(),
//                   SizedBox(height: 16),
//                   Text('Connecting to consultation...'),
//                 ],
//               ),
//             )
//           : const Center(
//               child: Text('Consultation Connected'),
//             ),
//     );
//   }
// }

// class RefundDialog extends StatefulWidget {
//   final String sessionId;
//   final String token;
//   final VoidCallback onRefundSuccess;
//   final Function(String) onRefundFailed;

//   const RefundDialog({
//     Key? key,
//     required this.sessionId,
//     required this.token,
//     required this.onRefundSuccess,
//     required this.onRefundFailed,
//   }) : super(key: key);

//   @override
//   _RefundDialogState createState() => _RefundDialogState();
// }

// class _RefundDialogState extends State<RefundDialog> {
//   bool _isProcessingRefund = false;

//   Future<void> _processRefund() async {
//     setState(() {
//       _isProcessingRefund = true;
//     });

//     try {
//       print("🔄 PROCESSING REFUND...");
//       print("📊 Session ID: ${widget.sessionId}");
      
//       // Replace this with your actual refund service/API call
//       final response = await _callRefundAPI(
//         sessionId: widget.sessionId,
//         token: widget.token,
//       );

//       if (response['success'] == true) {
//         print("✅ REFUND PROCESSED SUCCESSFULLY");
//         widget.onRefundSuccess();
//       } else {
//         throw Exception(response['message'] ?? 'Refund processing failed');
//       }

//     } catch (e) {
//       print("❌ REFUND FAILED: $e");
//       setState(() {
//         _isProcessingRefund = false;
//       });
//       widget.onRefundFailed(e.toString());
//     }
//   }

//   Future<Map<String, dynamic>> _callRefundAPI({
//     required String sessionId,
//     required String token,
//   }) async {
//     // Replace this with your actual API call
//     // Example using http package:
    
//     /*
//     final response = await http.post(
//       Uri.parse('${ApiConstants.baseUrl}/refund'),
//       headers: {
//         'Content-Type': 'application/json',
//         'Authorization': 'Bearer $token',
//       },
//       body: json.encode({
//         'session_id': sessionId,
//         'reason': 'consultation_timeout',
//         'timestamp': DateTime.now().toIso8601String(),
//       }),
//     );

//     if (response.statusCode == 200) {
//       return json.decode(response.body);
//     } else {
//       throw Exception('HTTP ${response.statusCode}: ${response.body}');
//     }
//     */

//     // Simulated API call for demonstration
//     await Future.delayed(const Duration(seconds: 2));
    
//     // Simulate success (replace with actual API logic)
//     return {
//       'success': true,
//       'message': 'Refund processed successfully',
//       'refund_id': 'REF_${DateTime.now().millisecondsSinceEpoch}',
//     };
//   }

//   @override
//   Widget build(BuildContext context) {
//     return AlertDialog(
//       title: const Row(
//         children: [
//           Icon(Icons.warning, color: Colors.orange),
//           SizedBox(width: 8),
//           Text('Connection Failed'),
//         ],
//       ),
//       content: Column(
//         mainAxisSize: MainAxisSize.min,
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text(
//             'We couldn\'t connect you to the consultation within the expected time.',
//             style: TextStyle(fontSize: 16),
//           ),
//           const SizedBox(height: 16),
//           const Text(
//             'Would you like to request a refund?',
//             style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
//           ),
//           if (_isProcessingRefund) ...[
//             const SizedBox(height: 16),
//             const Row(
//               children: [
//                 SizedBox(
//                   width: 20,
//                   height: 20,
//                   child: CircularProgressIndicator(strokeWidth: 2),
//                 ),
//                 SizedBox(width: 12),
//                 Text('Processing refund...'),
//               ],
//             ),
//           ],
//         ],
//       ),
//       actions: [
//         if (!_isProcessingRefund) ...[
//           TextButton(
//             onPressed: () {
//               Navigator.of(context).pop();
//             },
//             child: const Text('Cancel'),
//           ),
//           ElevatedButton(
//             onPressed: _processRefund,
//             style: ElevatedButton.styleFrom(
//               backgroundColor: Colors.orange,
//               foregroundColor: Colors.white,
//             ),
//             child: const Text('Request Refund'),
//           ),
//         ],
//       ],
//     );
//   }
// }

// // Exception class for timeout
// class TimeoutException implements Exception {
//   final String message;
//   final Duration timeout;

//   const TimeoutException(this.message, this.timeout);

//   @override
//   String toString() => 'TimeoutException: $message (timeout: ${timeout.inSeconds}s)';
// }