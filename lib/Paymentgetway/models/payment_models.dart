// Models and enums for payment system

class PaymentRequest {
  final String token;
  final String specialityId;
  final String price;
  final String patientName;
  final String phoneNumber;

  PaymentRequest({
    required this.token,
    required this.specialityId,
    required this.price,
    required this.patientName,
    required this.phoneNumber,
  });
}

enum PaymentStatus { pending, success, failed, expired }

class PaymentResponse {
  final String? qrCodeUrl;
  final String? qrCodeId;
  final String? razorpayOrderId;
  final String? paymentId;
  final PaymentStatus status;

  PaymentResponse({
    this.qrCodeUrl,
    this.qrCodeId,
    this.razorpayOrderId,
    this.paymentId,
    required this.status,
  });
}

class PaymentVerificationRequest {
  final String qrCodeId;
  final String razorpayOrderId;
  final String amount;
  final String token;

  PaymentVerificationRequest({
    required this.qrCodeId,
    required this.razorpayOrderId,
    required this.amount,
    required this.token,
  });

  Map<String, dynamic> toWebhookPayload() {
    return {
      "event": "payment.captured",
      "payload": {
        "payment": {
          "entity": {
            "id": qrCodeId,
            "order_id": razorpayOrderId,
            "amount": int.tryParse(amount) ?? 1,
            "currency": "INR",
            "status": "captured"
          }
        }
      }
    };
  }
}

class SessionResponse {
  final String? sessionId;
  final bool success;
  final String? error;

  SessionResponse({
    this.sessionId,
    required this.success,
    this.error,
  });

  factory SessionResponse.success(String sessionId) {
    return SessionResponse(
      sessionId: sessionId,
      success: true,
    );
  }

  factory SessionResponse.failure(String error) {
    return SessionResponse(
      success: false,
      error: error,
    );
  }
}
