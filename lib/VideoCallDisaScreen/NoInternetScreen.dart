import 'package:flutter/material.dart';

import '../screen_saver/screen_saveradd.dart';

import 'dart:async';

class NoInternetScreen extends StatefulWidget {
  const NoInternetScreen({super.key});

  @override
  State<NoInternetScreen> createState() => _NoInternetScreenState();
}

class _NoInternetScreenState extends State<NoInternetScreen> {
  //int _countdown = 10;
  // Timer? _timer;

  @override
  void initState() {
    super.initState();
    // _startCountdown();
  }

  // void _startCountdown() {
  //   _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
  //     if (_countdown > 1) {
  //       setState(() {
  //         _countdown--;
  //       });
  //     } else {
  //       _timer?.cancel();
  //       _navigateToImageCarousel();
  //     }
  //   });
  // }

  void _navigateToImageCarousel() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
          builder: (context) => const ImageCarousel(reportUrl: 'xyz')),
    );
  }

  @override
  void dispose() {
    //_timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off, size: 150, color: Colors.red),
            const SizedBox(height: 20),
            const Text(
              'No Internet Connection',
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold, color: Colors.red),
            ),
            const SizedBox(height: 10),
            const Text(
              'Please check your network settings.',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            // const SizedBox(height: 10),
            // Text(
            //   'Redirecting To Home in $_countdown seconds...',
            //   style: const TextStyle(fontSize: 14, color: Colors.orange),
            // ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _navigateToImageCarousel,
              style: ElevatedButton.styleFrom(
                elevation: 5,
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Go Back'),
            ),
          ],
        ),
      ),
    );
  }
}
