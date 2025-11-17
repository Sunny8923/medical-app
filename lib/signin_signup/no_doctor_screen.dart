import 'dart:async';

import 'package:flutter/material.dart';

import '../screen_saver/screen_saveradd.dart';

class NoDoctorScreen extends StatefulWidget {
  const NoDoctorScreen({super.key});

  @override
  _NoDoctorScreenState createState() => _NoDoctorScreenState();
}

class _NoDoctorScreenState extends State<NoDoctorScreen> {
  int countdown = 10;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    startCountdown();
  }

  void startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (countdown > 0) {
        setState(() => countdown--);
      } else {
        _timer?.cancel();
        Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (context) => const ImageCarousel(reportUrl: 'xyz')));
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.info_outline,
                  color: Color(0xFF204496), size: 60),
              const SizedBox(height: 20),
              const Text(
                "Doctor Unavailable",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                "Currently, this specialty doctor is not available.\n\n"
                "We apologize for the inconvenience. You can wait a moment or please select another speciality.",
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              Text(
                "Redirecting in $countdown seconds...",
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
