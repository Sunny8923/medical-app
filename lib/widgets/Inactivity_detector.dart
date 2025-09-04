// inactivity_widget.dart
import 'dart:async';
import 'package:flutter/material.dart';

class InactivityDetector {
  static final InactivityDetector _instance = InactivityDetector._internal();
  factory InactivityDetector() => _instance;
  InactivityDetector._internal();

  Timer? _inactivityTimer;
  VoidCallback? _onInactive;
  Duration _inactivityDuration = const Duration(minutes: 10);
  bool _isEnabled = true;
  DateTime? _lastActivityTime;

  // Initialize the inactivity detector
  void initialize({
    required VoidCallback onInactive,
    Duration? inactivityDuration,
  }) {
    _onInactive = onInactive;
    if (inactivityDuration != null) {
      _inactivityDuration = inactivityDuration;
    }
    _lastActivityTime = DateTime.now();

    // Debug print to verify duration
    print(
        'InactivityDetector initialized with duration: ${_inactivityDuration.inMinutes} minutes');
  }

  // Start or restart the inactivity timer
  void resetTimer() {
    if (!_isEnabled || _onInactive == null) return;

    _lastActivityTime = DateTime.now();
    _inactivityTimer?.cancel();

    // Debug print
    print(
        'InactivityDetector: Timer reset. Will trigger in ${_inactivityDuration.inMinutes} minutes');

    _inactivityTimer = Timer(_inactivityDuration, () {
      final now = DateTime.now();
      final timeSinceLastActivity = now.difference(_lastActivityTime!);

      print(
          'InactivityDetector: Timer fired after ${timeSinceLastActivity.inMinutes} minutes');

      // Double-check that enough time has actually passed
      if (timeSinceLastActivity >= _inactivityDuration) {
        print('InactivityDetector: Triggering inactivity callback');
        _onInactive?.call();
      } else {
        print('InactivityDetector: Not enough time passed, resetting timer');
        // If not enough time passed, reset the timer for the remaining duration
        final remainingDuration = _inactivityDuration - timeSinceLastActivity;
        _inactivityTimer = Timer(remainingDuration, () {
          _onInactive?.call();
        });
      }
    });
  }

  // Stop the timer
  void stopTimer() {
    print('InactivityDetector: Timer stopped');
    _inactivityTimer?.cancel();
  }

  // Enable/disable the detector
  void setEnabled(bool enabled) {
    print('InactivityDetector: ${enabled ? 'Enabled' : 'Disabled'}');
    _isEnabled = enabled;
    if (!enabled) {
      stopTimer();
    } else {
      resetTimer();
    }
  }

  // Get remaining time (for debugging)
  Duration? getRemainingTime() {
    if (_lastActivityTime == null) return null;
    final elapsed = DateTime.now().difference(_lastActivityTime!);
    final remaining = _inactivityDuration - elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  // Dispose resources
  void dispose() {
    print('InactivityDetector: Disposed');
    _inactivityTimer?.cancel();
    _onInactive = null;
    _lastActivityTime = null;
  }
}

// InactivityWrapper Widget
class InactivityWrapper extends StatefulWidget {
  final Widget child;
  final bool enableInactivityDetection;

  const InactivityWrapper({
    Key? key,
    required this.child,
    this.enableInactivityDetection = true,
  }) : super(key: key);

  @override
  State<InactivityWrapper> createState() => _InactivityWrapperState();
}

class _InactivityWrapperState extends State<InactivityWrapper> {
  final InactivityDetector _detector = InactivityDetector();

  @override
  void initState() {
    super.initState();
    if (widget.enableInactivityDetection) {
      _detector.resetTimer();
    }
  }

  @override
  void didUpdateWidget(InactivityWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enableInactivityDetection !=
        oldWidget.enableInactivityDetection) {
      _detector.setEnabled(widget.enableInactivityDetection);
    }
  }

  void _onUserActivity() {
    if (widget.enableInactivityDetection) {
      _detector.resetTimer();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enableInactivityDetection) {
      return widget.child;
    }

    return Listener(
      onPointerDown: (_) => _onUserActivity(),
      onPointerMove: (_) => _onUserActivity(),
      onPointerUp: (_) => _onUserActivity(),
      child: GestureDetector(
        onTap: () => _onUserActivity(),
        onScaleUpdate: (_) => _onUserActivity(), // ✅ covers pan + zoom
        onLongPress: () => _onUserActivity(),
        onDoubleTap: () => _onUserActivity(),
        behavior: HitTestBehavior.translucent,
        child: widget.child,
      ),
    );
  }

  @override
  void dispose() {
    if (widget.enableInactivityDetection) {
      _detector.stopTimer();
    }
    super.dispose();
  }
}

// Debug Widget (optional) - shows remaining time
class InactivityDebugWidget extends StatefulWidget {
  const InactivityDebugWidget({Key? key}) : super(key: key);

  @override
  State<InactivityDebugWidget> createState() => _InactivityDebugWidgetState();
}

class _InactivityDebugWidgetState extends State<InactivityDebugWidget> {
  late Timer _debugTimer;

  @override
  void initState() {
    super.initState();
    _debugTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _debugTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = InactivityDetector().getRemainingTime();
    if (remaining == null) return const SizedBox.shrink();

    return Positioned(
      top: 50,
      left: 10,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          'Inactivity: ${remaining.inMinutes}:${(remaining.inSeconds % 60).toString().padLeft(2, '0')}',
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      ),
    );
  }
}
