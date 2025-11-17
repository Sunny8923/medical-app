import 'package:PatientTabletApp/sliding_Card/Sliding_Card.dart';
import 'package:flutter/material.dart';

import '../constants/shared_pref.dart';
import '../screen_saver/screen_saveradd.dart';
import '../signin_signup/login_screen.dart';

class NavigationService {
  static Future<void> navigateToLoginOrHome(BuildContext context) async {
    await Future.delayed(const Duration(seconds: 2));

    try {
      bool isLoggedIn = await SharedPreferencesService.isLoggedIn();

      Widget destination = isLoggedIn
          ? const ImageCarousel(
              reportUrl: 'xyz',
            )
          : const LoginScreen();

      if (context.mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => destination),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    }
  }

  static Future<void> navigateToLoginOrSpecialities(
      BuildContext context) async {
    await Future.delayed(const Duration(seconds: 2));

    try {
      bool isLoggedIn = await SharedPreferencesService.isLoggedIn();

      Widget destination =
          isLoggedIn ? const SpecialitiesScreen() : const LoginScreen();

      if (context.mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => destination),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    }
  }
}
