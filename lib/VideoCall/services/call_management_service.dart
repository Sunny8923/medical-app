import 'package:PatientTabletApp/APIServices/base_api.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class CallManagementService {
  final String sessionId;
  final String token;
  final VoidCallback onNavigateToThankYou;
  final VoidCallback onNavigateToConnectionError;

  CallManagementService({
    required this.sessionId,
    required this.token,
    required this.onNavigateToThankYou,
    required this.onNavigateToConnectionError,
  });

  Future<void> handleCallEnd() async {
    print("📞 Handling call end");
    await _callEndedApiRequest();
    onNavigateToThankYou();
  }

  Future<void> _callEndedApiRequest() async {
    print('🔄 Starting call end API request...');
    print('🔄 Session ID: $sessionId');

    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse("$baseapi/patient/end_consultation"),
      );

      request.fields['session_id'] = sessionId;
      if (token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.headers['Content-Type'] = 'multipart/form-data';

      var response = await request.send();
      final responseBody = await response.stream.bytesToString();

      print('📡 Status Code: ${response.statusCode}');
      print('📡 Response body: $responseBody');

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
}
