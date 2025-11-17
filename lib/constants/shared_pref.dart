import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferencesService {
  static Future<bool> isLoggedIn() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool('isLoggedIn') ?? false;
  }

  static Future<void> setLoggedIn(bool value) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', value);
  }

  static Future<void> setAccessToken(String token) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', token);
  }

  static Future<void> setEnterpriseId(String enterpriseId) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('enterprise_id', enterpriseId);
    debugPrint("✅ Enterprise ID saved: $enterpriseId");
  }

  static Future<String?> getEnterpriseId() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString('enterprise_id');
  }

  static Future<void> setPhoneNumber(String phone) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('phone', phone);
  }

  static Future<String?> getPhoneNumber() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString('phone');
  }

  static Future<void> clearAll() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    debugPrint("🗑️ All SharedPreferences cleared");
  }

  static Future<void> debugPrintAll() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    Set<String> keys = prefs.getKeys();

    debugPrint("🔍 DEBUG: All SharedPreferences data:");
    for (String key in keys) {
      dynamic value = prefs.get(key);

      debugPrint("🔑 $key: $value (${value.runtimeType})");
    }
  }

  static Future<void> setDeviceId(String deviceId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("device_id", deviceId);
  }

  static Future<String?> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("device_id");
  }
}
