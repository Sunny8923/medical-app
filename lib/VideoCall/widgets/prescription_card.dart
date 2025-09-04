import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/prescription_data.dart';

class PrescriptionCard extends StatelessWidget {
  final PrescriptionData prescription;
  final DateFormat dateFormat;
  final DateFormat timeFormat;
  final DateTime currentDate;

  const PrescriptionCard({
    super.key,
    required this.prescription,
    required this.dateFormat,
    required this.timeFormat,
    required this.currentDate,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              prescription.drugName,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF243B6D),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Dosage: ${prescription.dosage} ${prescription.unit}',
              style: const TextStyle(fontSize: 16),
            ),
            Text(
              'Frequency: ${prescription.frequencyPattern}',
              style: const TextStyle(fontSize: 16),
            ),
            Text(
              'Duration: ${prescription.duration} days',
              style: const TextStyle(fontSize: 16),
            ),
            if (prescription.instruction != null &&
                prescription.instruction!.isNotEmpty)
              Text(
                'Instructions: ${prescription.instruction}',
                style: const TextStyle(fontSize: 16),
              ),
            if (prescription.notes != null && prescription.notes!.isNotEmpty)
              Text(
                'Notes: ${prescription.notes}',
                style: const TextStyle(fontSize: 16),
              ),
            const SizedBox(height: 8),
            Text(
              'Created: ${dateFormat.format(currentDate)} ${timeFormat.format(currentDate)}',
              style: const TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
