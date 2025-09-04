import 'dart:convert';

import 'package:PatientTabletApp/APIServices/base_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class DeviceManager {
  static Future<void> checkAppVersion(
    BuildContext context,
    String userId,
    String token,
  ) async {
    try {
      debugPrint('Checking app version for user: $userId');
      PackageInfo packageInfo = await PackageInfo.fromPlatform();
      String appVersion = packageInfo.version;
      debugPrint('App version for user $userId: $appVersion');
      final prefs = await SharedPreferences.getInstance();
      final tokenId = prefs.getInt('token_id')?.toString() ?? '';
      debugPrint('🔑 DeviceManager: Token ID from SharedPreferences: $tokenId');
      final url = Uri.parse('$baseapi/tab/check-app-version');
      final requestBody = {
        'user_id': userId,
        'app_version': appVersion,
        'token_id': tokenId,
      };
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        debugPrint(
          '✅ DeviceManager: Successfully parsed response: $jsonResponse',
        );

        // Check if update is required - fix nested data structure access
        if (jsonResponse['data'] != null &&
            jsonResponse['data']['update_required'] == true) {
          bool isMandatory = jsonResponse['data']['mandatory'] == true;
          debugPrint(
            '⚠️ DeviceManager: Update required. Mandatory: $isMandatory',
          );
          _showUpdateDialog(
            context,
            isMandatory,
            latestVersion: jsonResponse['data']['latest_version'],
            currentVersion: appVersion,
          );
        } else {
          debugPrint('✅ DeviceManager: App is up to date');
        }
      } else {
        debugPrint(
          '❌ DeviceManager: Failed to check version. Status: ${response.statusCode}',
        );
      }
    } catch (e) {
      debugPrint('❌ DeviceManager: Error checking app version: $e');
    }
  }

  static void _showUpdateDialog(
    BuildContext context,
    bool isMandatory, {
    String? latestVersion,
    String? currentVersion,
  }) {
    debugPrint(
      '📢 DeviceManager: Showing update dialog. Mandatory: $isMandatory',
    );

    // Get screen dimensions for responsive design
    final screenSize = MediaQuery.of(context).size;
    final dialogWidth =
        screenSize.width * 0.85 > 400 ? 400.0 : screenSize.width * 0.85;

    showDialog(
      context: context,
      barrierDismissible: !isMandatory,
      builder: (BuildContext context) {
        return WillPopScope(
          onWillPop: () async => !isMandatory,
          child: Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
            backgroundColor: Colors.transparent,
            child: Container(
              width: dialogWidth,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Close icon in the top-right corner (for all updates)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: IconButton(
                      icon: Icon(
                        Icons.close,
                        color: Colors.grey[500],
                        size: 22,
                      ),
                      onPressed: () {
                        debugPrint(
                          '👆 DeviceManager: User closed update dialog using X button',
                        );
                        Navigator.of(context).pop();
                      },
                      splashRadius: 20,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 10),
                      // Update icon
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: const Color(0xFF233C6D).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.system_update,
                          size: 40,
                          color: const Color(0xFF233C6D),
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Title
                      const Text(
                        'Update Available',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF233C6D),
                        ),
                      ),
                      const SizedBox(height: 15),
                      // Content
                      Text(
                        'A new version of the app is available. Please update to the latest version for the best experience.',
                        style: TextStyle(fontSize: 15, color: Colors.grey[700]),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 15),
                      // Version info
                      if (currentVersion != null && latestVersion != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 15,
                          ),
                          margin: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  'Current: $currentVersion',
                                  style: TextStyle(
                                    color: Colors.grey[700],
                                    fontSize: 14,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Icon(
                                Icons.arrow_forward,
                                size: 16,
                                color: Colors.grey[500],
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  'Latest: $latestVersion',
                                  style: TextStyle(
                                    color: Colors.green[700],
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 25),
                      // Update button - full width
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            debugPrint(
                              '👆 DeviceManager: User chose to update now',
                            );
                            _launchAppStore();
                            if (!isMandatory) {
                              Navigator.of(context).pop();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF233C6D),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            'Update Now',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static Future<void> _launchAppStore() async {
    // Use the correct package name
    const playStoreUrl =
        'https://play.google.com/store/apps/details?id=com.bharatteleclinic.doctor_app';

    debugPrint('🔗 DeviceManager: Launching Play Store URL: $playStoreUrl');
    final Uri url = Uri.parse(playStoreUrl);

    try {
      if (await canLaunchUrl(url)) {
        // Using external application mode to open the Play Store app directly
        await launchUrl(url, mode: LaunchMode.externalApplication);
        debugPrint('✅ DeviceManager: Successfully launched Play Store');
      } else {
        debugPrint('❌ DeviceManager: Could not launch $url');
        // Fallback to browser if Play Store app cannot be opened
        final fallbackUrl = Uri.parse(
          'https://play.google.com/store/apps/details?id=com.bharatteleclinic.doctor_app',
        );
        if (await canLaunchUrl(fallbackUrl)) {
          await launchUrl(fallbackUrl);
          debugPrint('✅ DeviceManager: Launched Play Store in browser');
        }
      }
    } catch (e) {
      debugPrint('❌ DeviceManager: Error launching Play Store: $e');
    }
  }
}
