import 'package:flutter/material.dart';

class TopSection extends StatelessWidget {
  const TopSection({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // This would contain your top section implementation
    return const SizedBox(); // Placeholder
  }
}

class OtpLoginScreen extends StatelessWidget {
  final String speciality;
  final String price;

  const OtpLoginScreen({
    Key? key,
    required this.speciality,
    required this.price,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // This would contain your OTP login screen implementation
    return Scaffold(
      appBar: AppBar(title: Text('OTP Login - $speciality')),
      body: Center(child: Text('Price: ₹$price')),
    );
  }
}
