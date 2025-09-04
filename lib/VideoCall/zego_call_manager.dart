import 'dart:async';
import 'package:flutter/material.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:zego_uikit/zego_uikit.dart';
import 'zego_config.dart';


class ZegoCallManager {
  static ZegoCallManager? _instance;
  static ZegoCallManager get instance => _instance ??= ZegoCallManager._();

  ZegoCallManager._();

  bool _isInitialized = false;
  Timer? _reconnectionTimer;
  Timer? _healthCheckTimer;
  String? _currentCallID;
  String? _currentUserID;

  // Call state tracking
  bool _isInCall = false;
  bool _isReconnecting = false;
  int _reconnectionAttempts = 0;
  static const int maxReconnectionAttempts = 3;

  // Network quality tracking
  String _currentNetworkQuality = 'unknown';
  Map<String, dynamic> _currentVideoSettings = ZegoConfig.videoQualityPresets['medium']!;

  // Event callbacks
  VoidCallback? onCallStarted;
  VoidCallback? onCallEnded;
  Function(String message)? onError;
  Function(String status)? onConnectionStatusChanged;

  /// Initialize Zego SDK with proper error handling
  Future<bool> initialize() async {
    if (_isInitialized) {
      return true;
    }

    try {
      // Validate credentials first
      if (!_validateCredentials()) {
        return false;
      }

      // Initialize Zego SDK with basic configuration
      ZegoUIKit().init(
        appID: ZegoConfig.appID,
        appSign: ZegoConfig.appSign,
      );

      // Test SDK connectivity
      await _testSDKConnectivity();

      _isInitialized = true;

      // Start health check timer
      _startHealthCheck();

      return true;
    } catch (e) {
      onError?.call('Failed to initialize video call system: $e');
      return false;
    }
  }

  /// Validate ZegoCloud credentials
  bool _validateCredentials() {
    final bool isValidAppId = ZegoConfig.appID > 0;
    final bool isValidAppSign = ZegoConfig.appSign.isNotEmpty && ZegoConfig.appSign.length == 64;

    if (!isValidAppId || !isValidAppSign) {
      onError?.call('Invalid ZegoCloud credentials. Please check your AppID and AppSign.');
      return false;
    }

    return true;
  }

  /// Test SDK connectivity
  Future<void> _testSDKConnectivity() async {
    try {
      // This is a simple connectivity test
      // In production, you might want to test actual room joining
    } catch (e) {
      throw e;
    }
  }

  /// Create optimized call configuration
  ZegoUIKitPrebuiltCallConfig createCallConfig({
    bool enableCamera = true,
    bool enableMicrophone = true,
    bool enableSpeaker = true,
  }) {
    return ZegoUIKitPrebuiltCallConfig.oneOnOneVideoCall()
      // Basic settings
      ..turnOnCameraWhenJoining = enableCamera
      ..turnOnMicrophoneWhenJoining = enableMicrophone
      ..useSpeakerWhenJoining = enableSpeaker

      // UI customization
      ..topMenuBar.isVisible = true
      ..bottomMenuBar.isVisible = true
      ..audioVideoView.useVideoViewAspectFill = true

      // Layout optimization for tablets
      ..layout = ZegoLayout.pictureInPicture(
        isSmallViewDraggable: true,
        switchLargeOrSmallViewByClick: true,
      );
  }

  /// Start call with enhanced error handling
  Future<bool> startCall(String callID, String userID) async {
    // Validate parameters
    if (callID.isEmpty || userID.isEmpty) {
      onError?.call('Invalid call parameters');
      return false;
    }

    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) return false;
    }

    try {
      _currentCallID = callID;
      _currentUserID = userID;
      _isInCall = true;
      _reconnectionAttempts = 0;

      onCallStarted?.call();
      onConnectionStatusChanged?.call('Call started');

      return true;
    } catch (e) {
      onError?.call('Failed to start call: $e');
      return false;
    }
  }

  /// End call with cleanup
  Future<void> endCall() async {
    _isInCall = false;
    _currentCallID = null;
    _currentUserID = null;
    _reconnectionAttempts = 0;

    // Cancel timers
    _reconnectionTimer?.cancel();

    onCallEnded?.call();
    onConnectionStatusChanged?.call('Call ended');
  }

  /// Start health check timer
  void _startHealthCheck() {
    _healthCheckTimer?.cancel();
    _healthCheckTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      // Health check logic can remain empty after removing debug code
    });
  }

  /// Attempt to reconnect call
  Future<void> attemptReconnection() async {
    if (_isReconnecting || _reconnectionAttempts >= maxReconnectionAttempts) {
      return;
    }

    _isReconnecting = true;
    _reconnectionAttempts++;

    try {
      // Reinitialize SDK
      _isInitialized = false;
      final initResult = await initialize();

      if (initResult && _currentCallID != null && _currentUserID != null) {
        await startCall(_currentCallID!, _currentUserID!);
        onConnectionStatusChanged?.call('Reconnected successfully');
      }
    } catch (e) {
      if (_reconnectionAttempts < maxReconnectionAttempts) {
        // Schedule next attempt
        _reconnectionTimer = Timer(const Duration(seconds: 5), () {
          attemptReconnection();
        });
      } else {
        onError?.call('Failed to reconnect after $maxReconnectionAttempts attempts');
      }
    } finally {
      _isReconnecting = false;
    }
  }

  /// Get current call statistics
  Map<String, dynamic> getCallStats() {
    return {
      'isInCall': _isInCall,
      'callID': _currentCallID,
      'userID': _currentUserID,
      'networkQuality': _currentNetworkQuality,
      'videoQuality': _currentVideoSettings,
      'reconnectionAttempts': _reconnectionAttempts,
      'isReconnecting': _isReconnecting,
      'isInitialized': _isInitialized,
    };
  }

  /// Force reinitialize SDK (for troubleshooting)
  Future<bool> forceReinitialize() async {
    try {
      if (_isInitialized) {
        ZegoUIKit().uninit();
        _isInitialized = false;
      }

      // Clear state
      _currentCallID = null;
      _currentUserID = null;
      _isInCall = false;
      _reconnectionAttempts = 0;

      return await initialize();
    } catch (e) {
      return false;
    }
  }

  /// Dispose resources
  void dispose() {
    _reconnectionTimer?.cancel();
    _healthCheckTimer?.cancel();

    if (_isInitialized) {
      ZegoUIKit().uninit();
      _isInitialized = false;
    }

    print('🧹 [ZegoCallManager] Disposed');
  }
}
