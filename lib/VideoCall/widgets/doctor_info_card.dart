import 'package:flutter/material.dart';

import '../models/doctor_info.dart';

class DoctorInfoCard extends StatelessWidget {
  final DoctorInfo doctorInfo;

  const DoctorInfoCard({super.key, required this.doctorInfo});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'Doctor: ${doctorInfo.name}',
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF243B6D),
              ),
            ),
            if (doctorInfo.licenseNumber.isNotEmpty)
              Text(
                'License: ${doctorInfo.licenseNumber}',
                style: const TextStyle(fontSize: 13),
              ),
          ],
        ),
      ),
    );
  }
}
