import 'package:flutter/material.dart';
import 'dart:async';

class BannerCarousel extends StatefulWidget {
  const BannerCarousel({Key? key}) : super(key: key);

  @override
  State<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<BannerCarousel> {
  int _currentIndex = 0;
  Timer? _autoSwitchTimer;

  // List of 5 sample banner images
  final List<String> bannerImages = [
    'assets/banners/bannerAd.png',
    // 'assets/banners/2.png',
    // 'assets/banners/3.png',
    // 'assets/banners/4.png',
    // 'assets/banners/5.png',
  ];

  @override
  void initState() {
    super.initState();
    // Auto-switch functionality
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startAutoSwitch();
    });
  }

  void _startAutoSwitch() {
    _autoSwitchTimer?.cancel();
    _autoSwitchTimer = Timer.periodic(const Duration(seconds: 6), (timer) {
      if (mounted) {
        setState(() {
          _currentIndex = (_currentIndex + 1) % bannerImages.length;
        });
      }
    });
  }

  void _switchToNext() {
    setState(() {
      _currentIndex = (_currentIndex + 1) % bannerImages.length;
    });
  }

  void _pauseAutoSwitch() {
    _autoSwitchTimer?.cancel();
  }

  void _resumeAutoSwitch() {
    _startAutoSwitch();
  }

  @override
  void dispose() {
    _autoSwitchTimer?.cancel();
    super.dispose();
  }

  // Function to determine if device is tablet
  bool isTablet(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final shortestSide = mediaQuery.size.shortestSide;
    return shortestSide >= 600;
  }

  // Get banner height based on device type
  double getBannerHeight(BuildContext context) {
    if (isTablet(context)) {
      return 180.0; // Tablet height
    } else {
      // Scale down for phone while maintaining aspect ratio
      final screenWidth = MediaQuery.of(context).size.width;
      final aspectRatio = 728 / 180; // Original aspect ratio
      return screenWidth / aspectRatio;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bannerHeight = getBannerHeight(context);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      height: bannerHeight,
      width: double.infinity,
      child: Stack(
        children: [
          // Static banner - just switches instantly
          GestureDetector(
            onTap: () {
              // Manual switch on tap
              _pauseAutoSwitch();
              _switchToNext();
              // Resume auto-switch after manual interaction
              Future.delayed(const Duration(seconds: 2), () {
                _resumeAutoSwitch();
              });
            },
            child: Container(
              width: double.infinity,
              height: bannerHeight,
              child: Image.asset(
                bannerImages[_currentIndex],
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  // Fallback widget in case image fails to load
                  return Container(
                    color: Colors.grey[300],
                    child: Center(
                      child: Text(
                        'Banner ${_currentIndex + 1}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[600],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Page indicators
        ],
      ),
    );
  }
}
