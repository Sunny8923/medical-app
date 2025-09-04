import 'package:flutter/services.dart';

class AudioHelper {
  static const MethodChannel _channel = MethodChannel('app.audio');

  /// Call this before playing the video
  static Future<void> forceSpeaker() async {
    try {
      await _channel.invokeMethod('setSpeakerOn');
    } on PlatformException catch (e) {
      print("Failed to set speaker: ${e.message}");
    }
  }
}
