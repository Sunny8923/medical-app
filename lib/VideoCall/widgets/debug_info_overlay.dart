import 'package:flutter/material.dart';

class DebugInfoOverlay extends StatelessWidget {
  final String callId;
  final String localUserId;
  final String callStatus;
  final bool isConnected;

  const DebugInfoOverlay({
    super.key,
    required this.callId,
    required this.localUserId,
    required this.callStatus,
    required this.isConnected,
  });

  @override
  Widget build(BuildContext context) {
    // Only show in debug mode
    if (const bool.fromEnvironment('dart.vm.product')) {
      return const SizedBox.shrink();
    }

    return Positioned(
      bottom: 160,
      right: 10,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Debug Info:',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                decoration: TextDecoration.none,
              ),
            ),
            Text(
              'Call: $callId',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 10,
                decoration: TextDecoration.none,
              ),
            ),
            Text(
              'User: $localUserId',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 10,
                decoration: TextDecoration.none,
              ),
            ),
            Text(
              'Status: $callStatus',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 10,
                decoration: TextDecoration.none,
              ),
            ),
            Text(
              'Net: ${isConnected ? "OK" : "OFF"}',
              style: TextStyle(
                color: isConnected ? Colors.green : Colors.red,
                fontSize: 10,
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
