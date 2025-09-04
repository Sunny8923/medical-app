import 'package:flutter/services.dart';

class KioskManager {
  static const MethodChannel _channel = MethodChannel('app.kiosk');

  static Future<void> startKiosk() async {
    try {
      await _channel.invokeMethod('startKiosk');
    } on PlatformException catch (e) {
      print('Failed to start kiosk: ${e.message}');
    }
  }
}
