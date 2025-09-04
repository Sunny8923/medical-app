import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

class ConnectivityProvider with ChangeNotifier {
  bool _isConnected = true;
  bool _isStable = true;
  late StreamSubscription<List<ConnectivityResult>> _subscription;
  Timer? _debounceTimer;
  int _fluctuationCount = 0;
  DateTime _lastFluctuationTime = DateTime.now();

  bool get isConnected => _isConnected;
  bool get isStable => _isStable;


  String get connectionStatus {
    if (!_isConnected) return "Disconnected";
    if (!_isStable) return "Unstable";
    return "Connected";
  }

  ConnectivityProvider() {
    _checkInitialConnectivity();
    _initialize();
  }

  // Check connectivity when provider is created
  Future<void> _checkInitialConnectivity() async {
    try {
      final results = await Connectivity().checkConnectivity();
      final hasConnection = results.contains(ConnectivityResult.mobile) ||
          results.contains(ConnectivityResult.wifi) ||
          results.contains(ConnectivityResult.ethernet);

      _isConnected = hasConnection;
      notifyListeners();

      print("📱 Initial connectivity check: ${hasConnection ? 'Connected' : 'Disconnected'}");
    } catch (e) {
      print("📱 Error checking initial connectivity: $e");
      // Default to true if we can't check
      _isConnected = true;
    }
  }

  void _initialize() {
    _subscription = Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      // Raw connectivity check
      final hasConnection = results.contains(ConnectivityResult.mobile) ||
          results.contains(ConnectivityResult.wifi) ||
          results.contains(ConnectivityResult.ethernet);

      print("📱 Raw connectivity change: ${hasConnection ? 'Connected' : 'Disconnected'} (${results.join(', ')})");

      // Check for rapid fluctuations (potential network instability)
      if (_isConnected != hasConnection) {
        _fluctuationCount++;
        final timeSinceLastFluctuation =
            DateTime.now().difference(_lastFluctuationTime).inSeconds;

        // Reset fluctuation count if it's been a while since the last one
        if (timeSinceLastFluctuation > 30) {
          _fluctuationCount = 1;
        }

        // Mark connection as unstable if fluctuating rapidly
        if (_fluctuationCount > 3 &&
            timeSinceLastFluctuation < 30) {
          _isStable = false;
          print("📱 Network marked as UNSTABLE due to rapid fluctuations");
          notifyListeners();
        }
        _lastFluctuationTime = DateTime.now();
      } else if (!_isStable && _fluctuationCount <= 1) {
        // Connection has been stable for a while
        _isStable = true;
        print("📱 Network marked as STABLE again");
        notifyListeners();
      }

      // Cancel any existing debounce timer
      _debounceTimer?.cancel();

      // Debounce connectivity changes (wait 3 seconds before updating state)
      // This prevents temporary fluctuations from affecting the app
      _debounceTimer = Timer(const Duration(seconds: 3), () {
        // Only notify if state actually changed
        if (_isConnected != hasConnection) {
          _isConnected = hasConnection;
          print("📱 Debounced connectivity state updated: ${hasConnection ? 'Connected' : 'Disconnected'}");
          notifyListeners();
        }
      });
    });
  }

  // Check connectivity on demand (useful for manual refresh)
  Future<bool> checkConnectivity() async {
    try {
      final results = await Connectivity().checkConnectivity();
      final hasConnection = results.contains(ConnectivityResult.mobile) ||
          results.contains(ConnectivityResult.wifi) ||
          results.contains(ConnectivityResult.ethernet);

      // Only update and notify if state changed
      if (_isConnected != hasConnection) {
        _isConnected = hasConnection;
        notifyListeners();
      }

      return hasConnection;
    } catch (e) {
      print("📱 Error checking connectivity: $e");
      return _isConnected; // Return current state if check fails
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    _debounceTimer?.cancel();
    super.dispose();
  }
}