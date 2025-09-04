import 'package:flutter/material.dart';

class FloatingPrintButton extends StatelessWidget {
  final VoidCallback onPressed;

  const FloatingPrintButton({
    super.key,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 5,
      left: MediaQuery.of(context).size.width / 2 - 35,
      child: Container(
        width: 70,
        height: 70,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 8,
              spreadRadius: 2,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: IconButton(
          icon: const Icon(Icons.print, color: Color(0xFF243B6D)),
          onPressed: onPressed,
        ),
      ),
    );
  }
}
