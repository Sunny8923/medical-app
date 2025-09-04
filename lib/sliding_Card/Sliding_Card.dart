import 'dart:async';
import 'dart:convert';
import 'package:PatientTabletApp/ApiServices/base_api.dart';
import 'package:PatientTabletApp/widgets/Inactivity_detector.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:connectivity_plus/connectivity_plus.dart';

import 'package:PatientTabletApp/sliding_Card/widgets/specialities_content.dart';
import '../VideoCallDisaScreen/NoInternetScreen.dart';
import '../check connection/connectivityProvider.dart';

// Banner Carousel Widget

class SpecialitiesScreen extends StatefulWidget {
  const SpecialitiesScreen({super.key});

  @override
  State<SpecialitiesScreen> createState() => _SpecialitiesScreenState();
}

class _SpecialitiesScreenState extends State<SpecialitiesScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;
  bool _hasShownHint = false;
  String userId = '';

  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;

  @override
  void initState() {
    super.initState();

    // Create animation controller
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);

    // Create slide animation
    _slideAnimation = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0.1, 0), // Slight horizontal movement
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
// Check for app updates after screen loads

    // Stop and reset animation after initial hint
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) {
        _animationController.stop();
        setState(() {
          _hasShownHint = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _connectivitySubscription.cancel();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> fetchSpecialities() async {
    // Try production API first, then staging as fallback
    final apiEndpoints = [
      // 'https://api.bharatteleclinic.co/tab/tb-speciality',
      // 'http://staging.bharatteleclinic.co/tab/tb-speciality',
      "$baseapi/tab/tb-speciality"
    ];

    for (int i = 0; i < apiEndpoints.length; i++) {
      try {
        print("Trying API endpoint ${i + 1}: ${apiEndpoints[i]}");
        final response = await http.get(
          Uri.parse(apiEndpoints[i]),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ).timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            throw Exception(
                "Request timeout - server took too long to respond");
          },
        );

        print("Response Status Code: ${response.statusCode}");

        if (response.statusCode == 200) {
          print("Response Body: ${response.body}");
          final decodedData = json.decode(response.body);
          if (decodedData != null && decodedData["specialities"] is List) {
            print(
                "Successfully loaded ${decodedData["specialities"].length} specialities from endpoint ${i + 1}");
            return List<Map<String, dynamic>>.from(decodedData["specialities"]);
          } else {
            throw Exception(
                "Invalid data format: 'specialities' field not found or not a list");
          }
        } else if (response.statusCode == 500) {
          print("Server error (500) from endpoint ${i + 1}, trying next...");
          if (i == apiEndpoints.length - 1) {
            throw Exception("All API endpoints returned server errors (500)");
          }
          continue;
        } else if (response.statusCode == 404) {
          print(
              "Endpoint not found (404) from endpoint ${i + 1}, trying next...");
          if (i == apiEndpoints.length - 1) {
            throw Exception(
                "All API endpoints returned 404 - endpoints might be incorrect");
          }
          continue;
        } else {
          throw Exception(
              "HTTP ${response.statusCode}: ${response.reasonPhrase}");
        }
      } catch (e) {
        print("Error with endpoint ${i + 1}: $e");
        if (i == apiEndpoints.length - 1) {
          // This is the last endpoint, so rethrow the error
          if (e.toString().contains("Failed host lookup") ||
              e.toString().contains("No address associated with hostname")) {
            throw Exception(
                "Network error - Please check your internet connection");
          } else if (e.toString().contains("timeout")) {
            throw Exception("Request timeout - All servers are not responding");
          } else if (e is Exception) {
            rethrow;
          } else {
            throw Exception(
                "Failed to load specialities from all endpoints: $e");
          }
        }
        // Continue to next endpoint
        continue;
      }
    }

    // This should never be reached, but just in case
    throw Exception("Failed to load specialities from all available endpoints");
  }

  // Fallback data in case API fails
  List<Map<String, dynamic>> getFallbackSpecialities() {
    return [
      {
        "speciality_id": 1,
        "speciality_name": "General Physician",
        "consultation_fee": 1.0
      },
      {
        "speciality_id": 2,
        "speciality_name": " Gynecologist",
        "consultation_fee": 1.0
      },
      {
        "speciality_id": 3,
        "speciality_name": "Dermatologist",
        "consultation_fee": 1.0
      },
      {
        "speciality_id": 4,
        "speciality_name": "Sexologist",
        "consultation_fee": 1.0
      },
      {
        "speciality_id": 5,
        "speciality_name": "Psychiatrist",
        "consultation_fee": 1.0
      },
      {
        "speciality_id": 6,
        "speciality_name": "Gastroenterologist",
        "consultation_fee": 1.0
      },
      {
        "speciality_id": 7,
        "speciality_name": "Pediatrician",
        "consultation_fee": 1.0
      },
      {
        "speciality_id": 8,
        "speciality_name": "ENT Specialist",
        "consultation_fee": 1.0
      },
      {
        "speciality_id": 9,
        "speciality_name": "Urologist",
        "consultation_fee": 1.0
      },
    ];
  }

  final Map<String, List<Map<String, dynamic>>> concerns = {
    "General Physician": [
      {"title": "Stomach pain", "image": 'assets/g1.1.jpg'}
    ],
    " Gynecologist": [
      {"title": "Period problems", "image": 'assets/gy1.1.jpg'}
    ],
    "Dermatologist": [
      {"title": "Acne Scars", "image": 'assets/d1.1.jpg'}
    ],
    "Sexologist": [
      {"title": "HIV Aids", "image": "assets/s1.1.jpg"}
    ],
    "Psychiatrist": [
      {"title": "Autism", "image": 'assets/psy1.1.jpg'}
    ],
    "Gastroenterologist": [
      {"title": "Indigestion", "image": 'assets/gas1.1.jpg'}
    ],
    "Pediatrician": [
      {"title": "Child health issues", "image": 'assets/ped1.1.jpg'}
    ],
    "ENT Specialist": [
      {"title": "Sore Throat", "image": 'assets/ent1.1.jpg'}
    ],
    "Urologist": [
      {"title": "kidney stones", "image": 'assets/uro1.1.jpg'}
    ],
  };

  @override
  Widget build(BuildContext context) {
    final isConnected = Provider.of<ConnectivityProvider>(context).isConnected;

    if (!isConnected) {
      return const NoInternetScreen(); // custom widget
    }

    return Scaffold(
      body: SafeArea(
        child: InactivityWrapper(
          enableInactivityDetection: true,
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: fetchSpecialities(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              } else if (snapshot.hasError) {
                // Show error but also provide fallback data
                return Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8.0),
                      color: Colors.orange.withOpacity(0.2),
                      child: Row(
                        children: [
                          const Icon(Icons.warning, color: Colors.orange),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "API Error: ${snapshot.error}. Using offline data.",
                              style: const TextStyle(
                                  color: Colors.orange, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SpecialitiesContent(
                        specialities: getFallbackSpecialities(),
                        hasShownHint: _hasShownHint,
                        slideAnimation: _slideAnimation,
                        concerns: concerns,
                      ),
                    ),
                  ],
                );
              } else {
                final specialities = snapshot.data ?? [];
                return SpecialitiesContent(
                  specialities: specialities,
                  hasShownHint: _hasShownHint,
                  slideAnimation: _slideAnimation,
                  concerns: concerns,
                );
              }
            },
          ),
        ),
      ),
    );
  }
}
