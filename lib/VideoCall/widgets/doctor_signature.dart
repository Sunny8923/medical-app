import 'package:flutter/material.dart';

import '../models/doctor_info.dart';

class DoctorSignatureWidget extends StatelessWidget {
  final DoctorInfo doctorInfo;
  final String token;

  const DoctorSignatureWidget({
    super.key,
    required this.doctorInfo,
    required this.token,
  });

  @override
  Widget build(BuildContext context) {
    if (doctorInfo.signatureUrl.isEmpty) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Doctor Signature:',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF243B6D),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: 80,
              width: 200,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  doctorInfo.signatureUrl,
                  fit: BoxFit.contain,
                  headers: {'Authorization': 'Bearer $token'},
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      alignment: Alignment.center,
                      child: const Text(
                        'Signature not available',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    );
                  },
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const Center(child: CircularProgressIndicator());
                  },
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              doctorInfo.name.trim(),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
