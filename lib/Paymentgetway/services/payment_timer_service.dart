import 'dart:async';

class PaymentTimerService {
  Timer? _countdownTimer;
  final StreamController<int> _timerController =
      StreamController<int>.broadcast();
  final StreamController<void> _expirationController =
      StreamController<void>.broadcast();

  int _remainingSeconds = 300; // 5 minutes
  bool _isExpired = false;

  Stream<int> get timerStream => _timerController.stream;
  Stream<void> get expirationStream => _expirationController.stream;

  int get remainingSeconds => _remainingSeconds;
  bool get isExpired => _isExpired;

  void startTimer({int durationSeconds = 300}) {
    _remainingSeconds = durationSeconds;
    _isExpired = false;

    print('⏰ Starting payment timer: ${durationSeconds}s');

    _countdownTimer?.cancel();

    // Emit initial value
    _timerController.add(_remainingSeconds);

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        _remainingSeconds--;
        _timerController.add(_remainingSeconds);

        if (_remainingSeconds <= 0) {
          _handleExpiration();
          timer.cancel();
        }
      }
    });
  }

  void _handleExpiration() {
    print('⏰ Payment timer expired');
    _isExpired = true;
    _expirationController.add(null);
  }

  String formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  void stopTimer() {
    print('🛑 Stopping payment timer');
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  void dispose() {
    stopTimer();
    _timerController.close();
    _expirationController.close();
  }
}
