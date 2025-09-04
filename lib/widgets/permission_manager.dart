import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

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
