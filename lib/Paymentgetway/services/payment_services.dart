// import 'dart:async';
// import 'dart:convert';
// import 'package:http/http.dart' as http;
// import 'package:crypto/crypto.dart';
// import '../../ApiServices/base_api.dart';
// import '../models/payment_models.dart';
//
// class PaymentService {
//   static final PaymentService _instance = PaymentService._internal();
//   factory PaymentService() => _instance;
//   PaymentService._internal();
//
//   static const String RAZORPAY_KEY_ID = "rzp_live_Erfo0J9KhDydDn";
//   static const String RAZORPAY_KEY_SECRET = "ajvN3dobkPGjLmxszHc3QIws";
//   static const String WEBHOOK_SECRET = "U2c9VpTGa6a@JxpR@JaB@bu";
//
//   // Specialty mapping
//   static const Map<String, String> _specialityMapping = {
//     "General Physician": "1",
//     "Gynecologist": "2",
//     "Dermatologist": "3",
//     "Sexologist": "4",
//     "Psychiatrist": "5",
//     "Gastroenterologist": "6",
//     "Pediatrician": "7",
//     "ENT Specialist": "8",
//     "Urologist": "9",
//     "Orthopedist": "10",
//     "Neurologist": "11",
//     "Cardiologist": "12",
//     "Nutritionist/Dietitian": "13",
//     "Diabetology": "14",
//     "Eye & Vision": "15",
//     "Dentist": "16",
//     "Pulmonologist": "17",
//     "Ayurveda": "18",
//     "Homeopathy": "19",
//     "Cancer": "20",
//     "Physiotherapist": "21",
//     "Nephrologist": "22",
//     "Trichologist": "23",
//   };
//
//   Timer? _paymentCheckTimer;
//   final StreamController<PaymentResponse> _paymentController =
//       StreamController<PaymentResponse>.broadcast();
//   final StreamController<String> _errorController =
//       StreamController<String>.broadcast();
//
//   Stream<PaymentResponse> get paymentStream => _paymentController.stream;
//   Stream<String> get errorStream => _errorController.stream;
//
//   String _generateSignature(String payload, String secretKey) {
//     final key = utf8.encode(secretKey);
//     final bytes = utf8.encode(payload);
//     final hmacSha256 = Hmac(sha256, key);
//     final digest = hmacSha256.convert(bytes);
//     return digest.toString();
//   }
//
//   String? _mapSpecialityToId(String speciality) {
//     String trimmed = speciality.trim();
//
//     // Check if it's already a numeric ID
//     if (RegExp(r'^\d+$').hasMatch(trimmed)) {
//       int? specialityNum = int.tryParse(trimmed);
//       if (specialityNum != null && specialityNum >= 1 && specialityNum <= 23) {
//         return trimmed;
//       }
//     }
//
//     // Try exact match
//     String? mappedId = _specialityMapping[trimmed];
//     if (mappedId != null) return mappedId;
//
//     // Try case-insensitive match
//     String? matchedKey = _specialityMapping.keys.firstWhere(
//       (key) => key.toLowerCase() == trimmed.toLowerCase(),
//       orElse: () => "",
//     );
//
//     if (matchedKey.isNotEmpty) {
//       return _specialityMapping[matchedKey];
//     }
//
//     // Try partial match
//     List<String> possibleMatches = _specialityMapping.keys
//         .where((key) => key.toLowerCase().contains(trimmed.toLowerCase()))
//         .toList();
//
//     if (possibleMatches.isNotEmpty) {
//       return _specialityMapping[possibleMatches.first];
//     }
//
//     return null;
//   }
//
//   Future<PaymentResponse> generateQRCode({
//     required String token,
//     required String specialityId,
//   }) async {
//     try {
//       print('🔍 Processing Specialty ID: "$specialityId"');
//
//       String? mappedId = _mapSpecialityToId(specialityId);
//       if (mappedId == null) {
//         throw Exception('Invalid specialty ID: $specialityId');
//       }
//
//       print('🆔 Mapped Specialty ID: $mappedId');
//
//       final url = Uri.parse('$baseapi/tab/paymoney-tb');
//       final request = http.MultipartRequest("POST", url);
//
//       request.headers.addAll({
//         'Authorization': 'Bearer $token',
//       });
//
//       request.fields['speciality_id'] = mappedId;
//
//       print('📤 Sending QR Code Request to: $url');
//       print('📋 Fields: ${request.fields}');
//
//       final streamedResponse = await request.send();
//       final response = await http.Response.fromStream(streamedResponse);
//
//       print('📥 Response Status: ${response.statusCode}');
//       print('📄 Response Body: ${response.body}');
//
//       if (response.statusCode == 200) {
//         final data = jsonDecode(response.body);
//
//         if (data.containsKey('error') && data['error'] != null) {
//           throw Exception('Server error: ${data['error']}');
//         }
//
//         final paymentData = PaymentResponse(
//           qrCodeUrl: data['qr_code_url'] ?? '',
//           qrCodeId: data['qr_code_id']?.toString() ?? '',
//           razorpayOrderId: data['razorpay_order_id'] ?? '',
//           status: PaymentStatus.pending,
//         );
//
//         if (paymentData.qrCodeUrl!.isEmpty) {
//           throw Exception('QR code URL not received from server');
//         }
//
//         print('✅ QR Code generated successfully!');
//         print('🔗 QR URL: ${paymentData.qrCodeUrl}');
//         print('🆔 QR ID: ${paymentData.qrCodeId}');
//
//         return paymentData;
//       } else {
//         String errorMessage = _getErrorMessage(response.statusCode);
//         throw Exception(errorMessage);
//       }
//     } catch (e) {
//       print('❌ QR Code Generation Error: $e');
//       _errorController.add(e.toString());
//       rethrow;
//     }
//   }
//
//   String _getErrorMessage(int statusCode) {
//     switch (statusCode) {
//       case 400:
//         return 'Bad request: Please check your inputs';
//       case 401:
//         return 'Authentication failed: Please login again';
//       case 404:
//         return 'Service not found: Please try again later';
//       case 500:
//         return 'Server error: Please try again later';
//       default:
//         return 'Failed to generate QR code: $statusCode';
//     }
//   }
//
//   void startPaymentStatusCheck(String qrCodeId) {
//     if (qrCodeId.isEmpty) {
//       print('❌ Cannot start payment check: Empty QR Code ID');
//       return;
//     }
//
//     print('🔄 Starting payment status monitoring for ID: $qrCodeId');
//
//     _paymentCheckTimer?.cancel();
//     _paymentCheckTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
//       _checkPaymentStatus(qrCodeId);
//     });
//   }
//
//   Future<void> _checkPaymentStatus(String qrCodeId) async {
//     try {
//       final response = await http.get(
//         Uri.parse('https://api.razorpay.com/v1/payments/qr_codes/$qrCodeId'),
//         headers: {
//           'Authorization':
//               'Basic ${base64Encode(utf8.encode('$RAZORPAY_KEY_ID:$RAZORPAY_KEY_SECRET'))}',
//           'Content-Type': 'application/json',
//         },
//       );
//
//       print('📋 Payment Status Check: ${response.statusCode}');
//
//       if (response.statusCode == 200) {
//         final data = jsonDecode(response.body);
//
//         // Check if payment is successful
//         bool isPaymentSuccessful = false;
//         String? paymentId;
//
//         if (data['status'] == 'closed' && data['close_reason'] == 'paid') {
//           isPaymentSuccessful = true;
//         } else if (data['status'] == 'paid' || data['status'] == 'used') {
//           isPaymentSuccessful = true;
//
//           final payments = data['payments'];
//           if (payments != null && payments.isNotEmpty) {
//             for (var payment in payments) {
//               if (payment['status'] == 'captured' ||
//                   payment['status'] == 'authorized') {
//                 paymentId = payment['id'];
//                 break;
//               }
//             }
//           }
//         }
//
//         if (isPaymentSuccessful) {
//           _paymentCheckTimer?.cancel();
//
//           final successData = PaymentResponse(
//             qrCodeId: qrCodeId,
//             paymentId: paymentId,
//            // razorpayOrderId: razorpayOrderId,
//             status: PaymentStatus.success,
//           );
//
//           _paymentController.add(successData);
//           print('✅ Payment successful detected!');
//         }
//       }
//     } catch (e) {
//       print('❌ Payment status check error: $e');
//     }
//   }
//
//   Future<bool> verifyPayment({
//     required String token,
//    // required String qrCodeId,
//     required String paymentId,
//     required String razorpayOrderId,
//     required String price,
//   }) async {
//     try {
//       print('📞 Calling live verification API...');
//
//       final payload = {
//         "event": "payment.captured",
//         "payload": {
//           "payment": {
//             "entity": {
//               "id": paymentId,
//               "order_id": razorpayOrderId,
//               "amount": int.tryParse(price) ?? 1,
//               "currency": "INR",
//               "status": "captured"
//             }
//           }
//         }
//       };
//
//       final payloadString = jsonEncode(payload);
//       final signature = _generateSignature(payloadString, WEBHOOK_SECRET);
//
//
//       // 🔍 Debugging prints
//       print('🛠️ Token: $token');
//       print('🛠️ Payload: $payloadString');
//       print('🛠️ Signature: $signature');
//       print('id:$paymentId');
//       print('order_id:$razorpayOrderId');
//
//
//       final response = await http.post(
//         Uri.parse('$baseapi/tab/live-verification'),
//         headers: {
//           'Authorization': 'Bearer $token',
//           'Content-Type': 'application/json',
//           'X-Razorpay-Signature': signature,
//         },
//         body: payloadString,
//       );
//
//       print('📥 Verification Response: ${response.statusCode}');
//       print('📄 Verification Body: ${response.body}');
//
//       if (response.statusCode == 200) {
//         final responseData = jsonDecode(response.body);
//         return responseData['event'] == 'payment.captured';
//       }
//
//       return false;
//     } catch (e) {
//       print('❌ Payment verification error: $e');
//       return false;
//     }
//   }
//
//   Future<String?> getSessionId({
//     required String token,
//     required String qrCodeId,
//   }) async {
//     try {
//       print('📞 Getting session ID...');
//
//       final response = await http.get(
//         Uri.parse('$baseapi/tab/check_pay_status/$qrCodeId'),
//         headers: {
//           'Authorization': 'Bearer $token',
//           'Content-Type': 'application/json',
//         },
//       );
//
//       print('📥 Session ID Response: ${response.statusCode}');
//
//       if (response.statusCode == 200) {
//         final responseData = jsonDecode(response.body);
//
//         if (responseData['consultation_session'] != null) {
//           final sessionId =
//               responseData['consultation_session']['session_id']?.toString();
//           print('✅ Session ID retrieved: $sessionId');
//           return sessionId;
//         }
//       }
//
//       return null;
//     } catch (e) {
//       print('❌ Session ID retrieval error: $e');
//       return null;
//     }
//   }
//
//   void stopPaymentMonitoring() {
//     print('🛑 Stopping payment monitoring');
//     _paymentCheckTimer?.cancel();
//     _paymentCheckTimer = null;
//   }
//
//   void dispose() {
//     stopPaymentMonitoring();
//     _paymentController.close();
//     _errorController.close();
//   }
// }


import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:crypto/crypto.dart';
import '../../ApiServices/base_api.dart';
import '../models/payment_models.dart';

class PaymentService {
  static final PaymentService _instance = PaymentService._internal();
  factory PaymentService() => _instance;
  PaymentService._internal();

  static const String RAZORPAY_KEY_ID = "rzp_live_Erfo0J9KhDydDn";
  static const String RAZORPAY_KEY_SECRET = "ajvN3dobkPGjLmxszHc3QIws";
  static const String WEBHOOK_SECRET = "U2c9VpTGa6a@JxpR@JaB@bu";

  // Specialty mapping
  static const Map<String, String> _specialityMapping = {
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

  Timer? _paymentCheckTimer;
  String? _currentRazorpayOrderId; // Store the order ID for later use

  final StreamController<PaymentResponse> _paymentController =
  StreamController<PaymentResponse>.broadcast();
  final StreamController<String> _errorController =
  StreamController<String>.broadcast();

  Stream<PaymentResponse> get paymentStream => _paymentController.stream;
  Stream<String> get errorStream => _errorController.stream;

  String _generateSignature(String payload, String secretKey) {
    final key = utf8.encode(secretKey);
    final bytes = utf8.encode(payload);
    final hmacSha256 = Hmac(sha256, key);
    final digest = hmacSha256.convert(bytes);
    return digest.toString();
  }

  String? _mapSpecialityToId(String speciality) {
    String trimmed = speciality.trim();

    // Check if it's already a numeric ID
    if (RegExp(r'^\d+$').hasMatch(trimmed)) {
      int? specialityNum = int.tryParse(trimmed);
      if (specialityNum != null && specialityNum >= 1 && specialityNum <= 23) {
        return trimmed;
      }
    }

    // Try exact match
    String? mappedId = _specialityMapping[trimmed];
    if (mappedId != null) return mappedId;

    // Try case-insensitive match
    String? matchedKey = _specialityMapping.keys.firstWhere(
          (key) => key.toLowerCase() == trimmed.toLowerCase(),
      orElse: () => "",
    );

    if (matchedKey.isNotEmpty) {
      return _specialityMapping[matchedKey];
    }

    // Try partial match
    List<String> possibleMatches = _specialityMapping.keys
        .where((key) => key.toLowerCase().contains(trimmed.toLowerCase()))
        .toList();

    if (possibleMatches.isNotEmpty) {
      return _specialityMapping[possibleMatches.first];
    }

    return null;
  }

  Future<PaymentResponse> generateQRCode({
    required String token,
    required String specialityId,
  }) async {
    try {
      print('🔍 Processing Specialty ID: "$specialityId"');

      String? mappedId = _mapSpecialityToId(specialityId);
      if (mappedId == null) {
        throw Exception('Invalid specialty ID: $specialityId');
      }

      print('🆔 Mapped Specialty ID: $mappedId');

      final url = Uri.parse('$baseapi/tab/paymoney-tb');
      final request = http.MultipartRequest("POST", url);

      request.headers.addAll({
        'Authorization': 'Bearer $token',
      });

      request.fields['speciality_id'] = mappedId;

      print('📤 Sending QR Code Request to: $url');
      print('📋 Fields: ${request.fields}');

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      print('📥 Response Status: ${response.statusCode}');
      print('📄 Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data.containsKey('error') && data['error'] != null) {
          throw Exception('Server error: ${data['error']}');
        }

        // Store the order ID for later use
        _currentRazorpayOrderId = data['razorpay_order_id'] ?? '';

        final paymentData = PaymentResponse(
          qrCodeUrl: data['qr_code_url'] ?? '',
          qrCodeId: data['qr_code_id']?.toString() ?? '',
          razorpayOrderId: _currentRazorpayOrderId!,
          status: PaymentStatus.pending,
        );

        if (paymentData.qrCodeUrl!.isEmpty) {
          throw Exception('QR code URL not received from server');
        }

        print('✅ QR Code generated successfully!');
        print('🔗 QR URL: ${paymentData.qrCodeUrl}');
        print('🆔 QR ID: ${paymentData.qrCodeId}');
        print('🆔 Order ID: ${paymentData.razorpayOrderId}');

        return paymentData;
      } else {
        String errorMessage = _getErrorMessage(response.statusCode);
        throw Exception(errorMessage);
      }
    } catch (e) {
      print('❌ QR Code Generation Error: $e');
      _errorController.add(e.toString());
      rethrow;
    }
  }

  String _getErrorMessage(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'Bad request: Please check your inputs';
      case 401:
        return 'Authentication failed: Please login again';
      case 404:
        return 'Service not found: Please try again later';
      case 500:
        return 'Server error: Please try again later';
      default:
        return 'Failed to generate QR code: $statusCode';
    }
  }

  void startPaymentStatusCheck(String qrCodeId) {
    if (qrCodeId.isEmpty) {
      print('❌ Cannot start payment check: Empty QR Code ID');
      return;
    }

    print('🔄 Starting payment status monitoring for ID: $qrCodeId');

    _paymentCheckTimer?.cancel();
    _paymentCheckTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      _checkPaymentStatus(qrCodeId);
    });
  }

  Future<void> _checkPaymentStatus(String qrCodeId) async {
    try {
      final response = await http.get(
        Uri.parse('https://api.razorpay.com/v1/payments/qr_codes/$qrCodeId'),
        headers: {
          'Authorization':
          'Basic ${base64Encode(utf8.encode('$RAZORPAY_KEY_ID:$RAZORPAY_KEY_SECRET'))}',
          'Content-Type': 'application/json',
        },
      );

      print('📋 Payment Status Check: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('📋 QR Code Status Data: $data');

        // Check if payment is successful
        bool isPaymentSuccessful = false;
        String? paymentId;
        String? orderIdFromPayment;

        if (data['status'] == 'closed' && data['close_reason'] == 'paid') {
          isPaymentSuccessful = true;

          // Get order ID from notes if available
          final notes = data['notes'];
          if (notes != null && notes['razorpay_order_id'] != null) {
            orderIdFromPayment = notes['razorpay_order_id'];
            print('📋 Found order ID in notes: $orderIdFromPayment');
          }

          // If QR code doesn't include payment details, fetch them separately
          if (orderIdFromPayment != null) {
            paymentId = await _getPaymentIdFromOrderId(orderIdFromPayment);
            print('📋 Retrieved payment ID: $paymentId');
          }
        } else if (data['status'] == 'paid' || data['status'] == 'used') {
          isPaymentSuccessful = true;

          final payments = data['payments'];
          if (payments != null && payments.isNotEmpty) {
            for (var payment in payments) {
              if (payment['status'] == 'captured' ||
                  payment['status'] == 'authorized') {
                paymentId = payment['id'];
                orderIdFromPayment = payment['order_id'];
                print('📋 Found captured payment ID: $paymentId');
                print('📋 Found captured order ID: $orderIdFromPayment');
                break;
              }
            }
          }
        }

        if (isPaymentSuccessful) {
          _paymentCheckTimer?.cancel();

          // Use the order ID from payment data, fallback to stored one
          String finalOrderId = orderIdFromPayment ?? _currentRazorpayOrderId ?? '';

          if (finalOrderId.isEmpty) {
            print('⚠️ Warning: No order ID found, this may cause verification issues');
          }

          // If we still don't have a payment ID, try to get it from the order
          if ((paymentId == null || paymentId.isEmpty) && finalOrderId.isNotEmpty) {
            paymentId = await _getPaymentIdFromOrderId(finalOrderId);
            print('📋 Fallback payment ID retrieval: $paymentId');
          }

          final successData = PaymentResponse(
            qrCodeId: qrCodeId,
            paymentId: paymentId ?? '',
            razorpayOrderId: finalOrderId,
            status: PaymentStatus.success,
          );

          _paymentController.add(successData);
          print('✅ Payment successful detected!');
          print('🆔 Final Payment ID: ${successData.paymentId}');
          print('🆔 Final Order ID: ${successData.razorpayOrderId}');
        }
      }
    } catch (e) {
      print('❌ Payment status check error: $e');
    }
  }

  // Helper method to get payment ID from order ID
  Future<String?> _getPaymentIdFromOrderId(String orderId) async {
    try {
      print('🔍 Fetching payment ID for order: $orderId');

      final response = await http.get(
        Uri.parse('https://api.razorpay.com/v1/orders/$orderId/payments'),
        headers: {
          'Authorization':
          'Basic ${base64Encode(utf8.encode('$RAZORPAY_KEY_ID:$RAZORPAY_KEY_SECRET'))}',
          'Content-Type': 'application/json',
        },
      );

      print('📋 Order Payments Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('📋 Order Payments Data: $data');

        final items = data['items'];
        if (items != null && items.isNotEmpty) {
          // Find the successful payment
          for (var payment in items) {
            if (payment['status'] == 'captured' || payment['status'] == 'authorized') {
              final paymentId = payment['id'];
              print('✅ Found payment ID from order: $paymentId');
              return paymentId;
            }
          }

          // If no captured payment found, return the latest payment
          final latestPayment = items.last;
          final paymentId = latestPayment['id'];
          print('📋 Using latest payment ID: $paymentId');
          return paymentId;
        }
      }

      return null;
    } catch (e) {
      print('❌ Error fetching payment ID from order: $e');
      return null;
    }
  }

  Future<bool> verifyPayment({
    required String token,
    required String paymentId,
    required String razorpayOrderId,
    required String price,
  }) async {
    try {
      print('📞 Calling live verification API...');

      // Validate required parameters
      if (paymentId.isEmpty) {
        print('❌ Payment ID is empty');
        return false;
      }

      if (razorpayOrderId.isEmpty) {
        print('❌ Order ID is empty');
        return false;
      }

      final payload = {
        "event": "payment.captured",
        "payload": {
          "payment": {
            "entity": {
              "id": paymentId,
              "order_id": razorpayOrderId,
              "amount": (int.tryParse(price) ?? 1) * 100, // Convert to paise
              "currency": "INR",
              "status": "captured"
            }
          }
        }
      };

      final payloadString = jsonEncode(payload);
      final signature = _generateSignature(payloadString, WEBHOOK_SECRET);

      // 🔍 Debugging prints
      print('🛠️ Token: $token');
      print('🛠️ Payload: $payloadString');
      print('🛠️ Signature: $signature');
      print('🛠️ Payment ID: $paymentId');
      print('🛠️ Order ID: $razorpayOrderId');
      print('🛠️ Price: $price');

      final response = await http.post(
        Uri.parse('$baseapi/tab/live-verification'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'X-Razorpay-Signature': signature,
        },
        body: payloadString,
      );

      print('📥 Verification Response: ${response.statusCode}');
      print('📄 Verification Body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return responseData['event'] == 'payment.captured';
      }

      return false;
    } catch (e) {
      print('❌ Payment verification error: $e');
      return false;
    }
  }

  Future<String?> getSessionId({
    required String token,
    required String qrCodeId,
  }) async {
    try {
      print('📞 Getting session ID...');

      final response = await http.get(
        Uri.parse('$baseapi/tab/check_pay_status/$qrCodeId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('📥 Session ID Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        if (responseData['consultation_session'] != null) {
          final sessionId =
          responseData['consultation_session']['session_id']?.toString();
          print('✅ Session ID retrieved: $sessionId');
          return sessionId;
        }
      }

      return null;
    } catch (e) {
      print('❌ Session ID retrieval error: $e');
      return null;
    }
  }

  void stopPaymentMonitoring() {
    print('🛑 Stopping payment monitoring');
    _paymentCheckTimer?.cancel();
    _paymentCheckTimer = null;
  }

  void dispose() {
    stopPaymentMonitoring();
    _paymentController.close();
    _errorController.close();
    _currentRazorpayOrderId = null; // Clear stored order ID
  }
}