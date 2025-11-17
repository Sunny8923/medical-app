import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../APIServices/base_api.dart';
import '../../constants/shared_pref.dart';
import 'auth_result.dart';

class AuthenticationService {
  static Future<AuthResult> sendOtp(String phoneNumber) async {
    try {
      final url = Uri.parse("$baseapi/user/enterprise_gen_otp");
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"number": phoneNumber}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['enterprise_id'] != null) {
        String enterpriseId = data['enterprise_id'].toString();

        await SharedPreferencesService.setEnterpriseId(enterpriseId);
        await SharedPreferencesService.setPhoneNumber(phoneNumber);

        return AuthResult.success("OTP sent to $phoneNumber");
      } else {
        return AuthResult.error("${data['message'] ?? 'Unknown error'}");
      }
    } catch (e) {
      return AuthResult.error("Error: $e");
    }
  }

  static Future<AuthResult> verifyOtpAndLogin(
      String phoneNumber, String otp) async {
    try {
      final savedEnterpriseId =
          await SharedPreferencesService.getEnterpriseId();

      final url = Uri.parse("$baseapi/user/enter_verify_otp");
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "number": phoneNumber,
          "otp": otp,
          "enterprise_id": savedEnterpriseId,
        }),
      );

      final data = jsonDecode(response.body);

      debugPrint("Decoded response: $data");
      debugPrint("Response status: ${response.statusCode}");
      debugPrint("Response body: ${response.body}");

      if (response.statusCode == 200 && data['access_token'] != null) {
        await SharedPreferencesService.setLoggedIn(true);
        await SharedPreferencesService.setAccessToken(data['access_token']);

        // Save enterprise_id from API response
        await _saveEnterpriseIdFromResponse(data);
        await _saveDeviceIdFromResponse(data);

        return AuthResult.success("Login successful");
      } else {
        return AuthResult.error("$data");
      }
    } catch (e) {
      return AuthResult.error("Error: $e");
    }
  }

  static Future<void> _saveEnterpriseIdFromResponse(
      Map<String, dynamic> data) async {
    if (data.containsKey('enterprise_id')) {
      await SharedPreferencesService.setEnterpriseId(
          data['enterprise_id'].toString());
      debugPrint("✅ Enterprise ID saved: ${data['enterprise_id']}");
    } else if (data.containsKey('user') &&
        data['user'].containsKey('enterprise_id')) {
      await SharedPreferencesService.setEnterpriseId(
          data['user']['enterprise_id'].toString());
      debugPrint(
          "✅ Enterprise ID saved from user object: ${data['user']['enterprise_id']}");
    } else {
      debugPrint("⚠️ Enterprise ID not found in API response");
      debugPrint("Available fields: ${data.keys.toList()}");
    }
  }

  static Future<void> _saveDeviceIdFromResponse(
      Map<String, dynamic> data) async {
    if (data.containsKey("device_id")) {
      await SharedPreferencesService.setDeviceId(data["device_id"].toString());
      debugPrint("✅ Device ID saved: ${data['device_id']}");
    } else if (data.containsKey("user") &&
        data["user"].containsKey("device_id")) {
      await SharedPreferencesService.setDeviceId(
          data["user"]["device_id"].toString());
      debugPrint(
          "✅ Device ID saved from user object: ${data['user']['device_id']}");
    } else {
      debugPrint("⚠️ Device ID not found in API response");
    }
  }
}
