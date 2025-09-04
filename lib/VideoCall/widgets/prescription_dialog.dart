import 'package:flutter/material.dart';

import '../tab_prescription_screen.dart';

class PrescriptionDialog extends StatelessWidget {
  final String sessionId;
  final String token;

  const PrescriptionDialog({
    super.key,
    required this.sessionId,
    required this.token,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          children: [
            // Dialog Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color(0xFF243B6D),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      "Bharat Tele Clinic - Prescriptions",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            // Dialog Content
            Expanded(
              child: TabPrescriptionScreen(
                sessionId: sessionId,
                token: token,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
