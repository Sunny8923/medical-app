import 'package:flutter/material.dart';

import '../models/doctor_info.dart';

class DoctorInfoHeader extends StatelessWidget {
  final DoctorInfo doctorInfo;
  final bool isTablet;
  final double topPadding;

  const DoctorInfoHeader({
    super.key,
    required this.doctorInfo,
    required this.isTablet,
    required this.topPadding,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: topPadding,
      left: isTablet ? 20 : 12,
      right: isTablet ? null : null,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: isTablet ? 500 : MediaQuery.of(context).size.width - 24,
        ),
        padding: EdgeInsets.all(isTablet ? 16 : 12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 6,
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctorInfo.name,
                    softWrap: true,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isTablet ? 20 : 16,
                      fontWeight: FontWeight.bold,
                      decoration: TextDecoration.none,
                      shadows: const [
                        Shadow(
                          offset: Offset(0, 1),
                          blurRadius: 2,
                          color: Colors.black26,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${doctorInfo.qualification}, ${doctorInfo.speciality}',
                    softWrap: true,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      decoration: TextDecoration.none,
                      fontSize: isTablet ? 16 : 13,
                      color: Colors.white70,
                      shadows: const [
                        Shadow(
                          offset: Offset(0, 1),
                          blurRadius: 2,
                          color: Colors.black26,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
