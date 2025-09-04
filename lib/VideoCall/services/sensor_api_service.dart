import 'dart:async';
import 'package:http/http.dart' as http;

/// Service class for handling sensor data API communication
class SensorApiService {
  final String baseUrl;
  final String token;
  final String sessionId;
  Timer? _apiTimer;

  // Last sent values to prevent duplicate API calls with same data
  double _lastSentOxygen = -1;
  double _lastSentHeartRate = -1;
  double _lastSentTemp = -1;
  bool _isPaused = false;

  SensorApiService({
    required this.baseUrl,
    required this.token,
    required this.sessionId,
  });

  void pauseDataTransmission() {
    _isPaused = true;
    print('Sensor data transmission paused');
  }

  void resumeDataTransmission() {
    _isPaused = false;
    print('Sensor data transmission resumed');
  }

  void startSendingData(
    double Function() getOxygen,
    double Function() getHeartRate,
    double Function() getTemp,
  ) {
    _apiTimer?.cancel();
    _apiTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_isPaused) {
        print('Skipping sensor data transmission - paused');
        return;
      }

      final oxygen = getOxygen();
      final heartRate = getHeartRate();
      final temp = getTemp();

      if ((oxygen > 0 || heartRate > 0 || temp > 0) &&
          (oxygen != _lastSentOxygen ||
              heartRate != _lastSentHeartRate ||
              temp != _lastSentTemp)) {
        sendSensorData(oxygen, heartRate, temp);
        _lastSentOxygen = oxygen;
        _lastSentHeartRate = heartRate;
        _lastSentTemp = temp;
      }
    });
  }

  void stopSendingData() {
    _apiTimer?.cancel();
    _apiTimer = null;
  }

  Future<void> sendSensorData(
      double oxygen, double heartRate, double temp) async {
    try {
      var request = http.MultipartRequest(
          'POST', Uri.parse('$baseUrl/patient/patient-oxy-vital'));

      request.fields['session_id'] = sessionId;
      request.fields['temperature'] = temp.toString();
      request.fields['heart_rate'] = heartRate.toString();
      request.fields['oxygen_saturation'] = oxygen.toString();
      request.headers['Authorization'] = 'Bearer $token';

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        print('Vitals sent successfully: ${response.body}');
      } else {
        print('Failed to send vitals: ${response.statusCode}');
        print('Response: ${response.body}');
      }
    } catch (e) {
      print('Exception when sending vitals data: $e');
    }
  }

  Future<bool> sendDataNow(double oxygen, double heartRate, double temp) async {
    try {
      await sendSensorData(oxygen, heartRate, temp);
      return true;
    } catch (e) {
      return false;
    }
  }
}
