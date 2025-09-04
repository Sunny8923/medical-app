// Zego configuration file - move credentials to environment variables in production
class ZegoConfig {
  // TODO: Move these to environment variables or secure storage
  static const int appID = 584028794;
  static const String appSign = "a11b4bd7368b5c96e3a87a3f7db21803b8f39a76f09604e7ce165d79d7e588b1";

  // Video quality presets for different network conditions
  static const Map<String, Map<String, dynamic>> videoQualityPresets = {
    'high': {
      'bitrate': 1200,
      'resolution': {'width': 1280, 'height': 720},
      'fps': 30,
    },
    'medium': {
      'bitrate': 800,
      'resolution': {'width': 854, 'height': 480},
      'fps': 24,
    },
    'low': {
      'bitrate': 400,
      'resolution': {'width': 640, 'height': 360},
      'fps': 15,
    },
    'poor': {
      'bitrate': 200,
      'resolution': {'width': 480, 'height': 270},
      'fps': 10,
    },
  };

  // Error codes that require immediate action
  static const List<int> criticalErrorCodes = [
    1002001, // Login failed
    1002002, // Login timeout
    1002006, // Room login failed
    1002007, // Room login timeout
    3000001, // Network error
    3000002, // Server error
  ];

  // Network quality levels
  static const Map<int, String> networkQualityLevels = {
    0: 'Unknown',
    1: 'Excellent',
    2: 'Good',
    3: 'Fair',
    4: 'Poor',
    5: 'Bad',
  };
}

