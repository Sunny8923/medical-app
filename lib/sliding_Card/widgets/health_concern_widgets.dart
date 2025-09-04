import 'package:flutter/material.dart';

import '../../signin_signup/otp_login.dart';

class HealthConcernsList extends StatelessWidget {
  final List<Map<String, dynamic>> specialities;
  final Map<String, List<Map<String, dynamic>>> concerns;

  const HealthConcernsList({
    Key? key,
    required this.specialities,
    required this.concerns,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 190,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: _buildHealthConcerns(),
      ),
    );
  }

  List<Widget> _buildHealthConcerns() {
    List<Widget> concernWidgets = [];
    for (var speciality in specialities) {
      if (concerns.containsKey(speciality['speciality_name'])) {
        for (var concern in concerns[speciality['speciality_name']]!) {
          concernWidgets.add(
            HealthConcernCard(
              data: concern,
              specialityName: speciality['speciality_name'],
              price: speciality['consultation_fee'].toString(),
            ),
          );
        }
      }
    }
    return concernWidgets;
  }
}

// Individual health concern card
class HealthConcernCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String specialityName;
  final String price;

  const HealthConcernCard({
    Key? key,
    required this.data,
    required this.specialityName,
    required this.price,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _navigateToOtpLogin(context),
      child: Container(
        width: 200,
        margin: const EdgeInsets.only(right: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HealthConcernImage(imagePath: data['image']!),
            HealthConcernInfo(
              title: data['title']!,
              price: price,
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToOtpLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OtpLoginScreen(
          speciality: specialityName,
          price: price,
        ),
      ),
    );
  }
}

// Health concern image component
class HealthConcernImage extends StatelessWidget {
  final String imagePath;

  const HealthConcernImage({Key? key, required this.imagePath})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      child: Image.asset(
        imagePath,
        height: 130,
        width: double.infinity,
        fit: BoxFit.cover,
      ),
    );
  }
}

// Health concern info component
class HealthConcernInfo extends StatelessWidget {
  final String title;
  final String price;

  const HealthConcernInfo({
    Key? key,
    required this.title,
    required this.price,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 200,
          child: Text(
            title,
            textAlign: TextAlign.left,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(
          "₹$price",
          style: const TextStyle(
              fontSize: 13, color: Colors.red, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
