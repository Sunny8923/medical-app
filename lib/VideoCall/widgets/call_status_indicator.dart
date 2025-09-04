import 'package:flutter/material.dart';

class CallStatusIndicator extends StatelessWidget {
  final String callStatus;
  final bool zegoInitialized;
  final bool isTablet;
  final double topPadding;

  const CallStatusIndicator({
    super.key,
    required this.callStatus,
    required this.zegoInitialized,
    required this.isTablet,
    required this.topPadding,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: topPadding + 80,
      left: isTablet ? 20 : 12,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: zegoInitialized
              ? Colors.green.withValues(alpha: 0.8)
              : Colors.orange.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              zegoInitialized ? Icons.videocam : Icons.videocam_off,
              color: Colors.white,
              size: 16,
            ),
            const SizedBox(width: 4),
            Text(
              callStatus,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
