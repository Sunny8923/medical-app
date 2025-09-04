import 'dart:async';
import 'dart:convert';

import 'package:PatientTabletApp/widgets/Inactivity_detector.dart';
import 'package:PatientTabletApp/widgets/banner_carousel.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../APIServices/base_api.dart';
import '../Paymentgetway/payment_screen.dart';
import 'no_doctor_screen.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String phoneNumber;
  final String speciality;
  final String price;
  final String name;
  final bool showSuccessMessage;

  const OtpVerificationScreen({
    super.key,
    required this.phoneNumber,
    required this.speciality,
    required this.price,
    required this.name,
    this.showSuccessMessage = false,
  });

  @override
  _OtpVerificationScreenState createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final TextEditingController otpController = TextEditingController();
  bool isLoading = false;
  bool canResendOtp = false;
  int countdownSeconds = 60;
  Timer? countdownTimer;
  String token = '';

  // 🔧 ULTIMATE SAFE SNACKBAR METHOD - BULLETPROOF VERSION
  void showSnackbar(String message) {
    // Multiple layers of safety checks
    if (!mounted) {
      print("⚠️ Cannot show snackbar - widget unmounted");
      return;
    }

    // Use addPostFrameCallback to ensure widget tree is stable
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Double-check mounted status after frame callback
      if (!mounted) {
        print("⚠️ Widget unmounted in post frame callback");
        return;
      }

      try {
        // Final context check before showing snackbar
        if (context.mounted) {
          final scaffoldMessenger = ScaffoldMessenger.maybeOf(context);
          if (scaffoldMessenger != null) {
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Text(message),
                duration: const Duration(seconds: 3),
              ),
            );
            print("✅ Snackbar shown successfully: $message");
          } else {
            print("⚠️ No ScaffoldMessenger found in context");
          }
        } else {
          print("⚠️ Context not mounted in post frame callback");
        }
      } catch (e) {
        print("⚠️ Error showing snackbar: $e");
        // Fallback - just print the message
        print("📱 MESSAGE: $message");
      }
    });
  }

// 🔧 ULTRA-SAFE NAVIGATION METHODS
  void navigateToNoDoctorScreen() {
    if (!mounted) {
      print("⚠️ Cannot navigate - widget unmounted");
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        print("⚠️ Widget unmounted during navigation callback");
        return;
      }

      try {
        if (context.mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const NoDoctorScreen()),
          );
          print("✅ Navigation to NoDoctorScreen successful");
        } else {
          print("⚠️ Context not mounted - cannot navigate to NoDoctorScreen");
        }
      } catch (e) {
        print("⚠️ Error navigating to NoDoctorScreen: $e");
      }
    });
  }

  void navigateToPayment({
    required String name,
    required String phoneNumber,
    required String token,
    required String price,
    required String specialityId,
  }) {
    if (!mounted) {
      print("⚠️ Cannot navigate - widget unmounted");
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        print("⚠️ Widget unmounted during payment navigation callback");
        return;
      }

      try {
        if (context.mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => PaymentScreen(
                name: name,
                phoneNumber: phoneNumber,
                token: token,
                price: price,
                specialityId: specialityId,
              ),
            ),
          );
          print("✅ Navigation to payment successful");
        } else {
          print("⚠️ Context not mounted - cannot navigate to payment");
        }
      } catch (e) {
        print("⚠️ Error navigating to payment: $e");
      }
    });
  }

  @override
  void initState() {
    super.initState();
    startCountdown();

    // Show success message if needed
    if (widget.showSuccessMessage) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showSnackbar('OTP sent successfully');
      });
    }
  }

  void startCountdown() {
    setState(() => canResendOtp = false);
    countdownTimer?.cancel();
    countdownSeconds = 60;

    countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (countdownSeconds > 0) {
        setState(() => countdownSeconds--);
      } else {
        timer.cancel();
        setState(() => canResendOtp = true);
      }
    });
  }

  void showDialogBox(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Notification"),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text("OK"),
            ),
          ],
        );
      },
    );
  }

  Future<bool> checkDoctorAvailability(
      String token, String specialityId) async {
    try {
      final Uri apiUrl =
          Uri.parse("$baseapi/tab/is_speciality_doctors_available");

      Map<String, String> specialityMapping = {
        "General Physician": "1",
        "Gynecologist": "2",
        "Dermatologist": "3",
        "Sexologist": "4",
        "Psychiatrist": "5",
        "Gastroenterologist": "6",
        "Pediatrician": "7",
        "ENT Specialist": "8",
        "Urologist": "9",
        "Orthopedist": "10",
        "Neurologist": "11",
        "Cardiologist": "12",
        "Nutritionist/Dietitian": "13",
        "Diabetology": "14",
        "Eye & Vision": "15",
        "Dentist": "16",
        "Pulmonologist": "17",
        "Ayurveda": "18",
        "Homeopathy": "19",
        "Cancer": "20",
        "Physiotherapist": "21",
        "Nephrologist": "22",
        "Trichologist": "23",
      };

      // Trim whitespace from specialityId
      String trimmedSpecialityId = specialityId.trim();

      // Check if it's already a numeric ID
      String mappedSpecialityId;
      if (RegExp(r'^\d+$').hasMatch(trimmedSpecialityId)) {
        // If it's already a numeric ID, use it directly
        mappedSpecialityId = trimmedSpecialityId;
      } else {
        // Otherwise, look up in the mapping
        mappedSpecialityId =
            specialityMapping[trimmedSpecialityId] ?? trimmedSpecialityId;
      }

      print("📤 Checking Doctor Availability");
      print("➡️ API URL: $apiUrl");
      print("➡️ Speciality Name: $trimmedSpecialityId");
      print("➡️ Mapped Speciality ID: $mappedSpecialityId");

      // Create a multipart request for form-data
      var request = http.MultipartRequest('POST', apiUrl);

      // Add headers
      request.headers.addAll({
        "Authorization": "Bearer $token",
      });

      // Add form fields
      request.fields['speciality_id'] = mappedSpecialityId;

      // Send the request
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      print("📥 Doctor Availability Response:");
      print("⬅️ Status Code: ${response.statusCode}");
      print("⬅️ Response Body: ${response.body}");

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);

        if (data["error"] != null) {
          print("❌ API returned error: ${data["error"]}");
          return false;
        }

        bool consultationsAvailable = data["consultations_available"] ?? false;
        int availableCount = data["available_consultation_count"] ?? 0;
        String message = data["message"] ?? "";

        print("🏥 Availability Result:");
        print("✅ Available: $consultationsAvailable");
        print("📊 Count: $availableCount");
        print("💬 Message: $message");

        return consultationsAvailable;
      } else {
        print("❌ API request failed with status code: ${response.statusCode}");
        return false;
      }
    } catch (e) {
      print("❌ Exception checking doctor availability: ${e.toString()}");
      return false;
    }
  }

  Future<void> resendOtp() async {
    if (!mounted) {
      print("⚠️ Cannot resend OTP - widget unmounted");
      return;
    }

    setState(() => isLoading = true);

    try {
      print("📤 Starting OTP Resend Request");

      var sessionBox = await Hive.openBox('sessionBox');
      final sessionCookie = sessionBox.get('session_cookie');

      if (sessionCookie == null) {
        print("⚠️ No session cookie found - may fail to resend OTP");
      }

      final Uri apiUrl = Uri.parse("$baseapi/tab/resend-otp");

      print("➡️ Endpoint: $apiUrl");
      print("➡️ Using session cookie: ${sessionCookie != null ? 'Yes' : 'No'}");

      final response = await http.post(
        apiUrl,
        headers: {
          "Content-Type": "application/x-www-form-urlencoded",
          if (sessionCookie != null) "Cookie": sessionCookie,
        },
      );

      print("📥 Response Received:");
      print("⬅️ Status Code: ${response.statusCode}");
      debugPrint("⬅️ Body: ${response.body}", wrapWidth: 1024);

      String? setCookie = response.headers['set-cookie'];
      print("Storing updated session cookie: $setCookie");
      await sessionBox.put('session_cookie', setCookie);

      if (!mounted) {
        print("Widget unmounted after OTP resend response");
        return;
      }

      final Map<String, dynamic> data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        showSnackbar('OTP resent successfully');
        startCountdown();
      } else {
        showSnackbar(
            data["message"] ?? data["error"] ?? 'Failed to resend OTP');
      }
    } catch (e) {
      print("❌ Error during OTP resend: $e");
      if (mounted) {
        showSnackbar('Error: ${e.toString()}');
      }
    } finally {
      // Safe setState in finally block
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> verifyOtp() async {
    final otp = otpController.text.trim();
    if (otp.isEmpty || otp.length != 4) {
      showSnackbar('Enter a valid OTP');
      return;
    }

    if (!mounted) return;
    setState(() => isLoading = true);

    try {
      final Uri apiUrl = Uri.parse("$baseapi/tab/verify-otp");
      // Fixed: Get SharedPreferences instance properly
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      print("📤 Starting OTP Verification Request");
      print("➡️ Endpoint: $apiUrl");
      print("➡️ Entered OTP: $otp");

      // Retrieve stored session cookie using Hive
      var sessionBox = await Hive.openBox('sessionBox');
      final sessionCookie = sessionBox.get('session_cookie');

      final Map<String, String> headers = {
        "Content-Type": "application/x-www-form-urlencoded",
        if (sessionCookie != null) "Cookie": sessionCookie,
      };

      final Map<String, String> body = {
        "otp": otp,
      };

      final response = await http.post(
        apiUrl,
        headers: headers,
        body: body,
      );

      print("📥 Response Received:");
      print("⬅️ Status Code: ${response.statusCode}");
      debugPrint("⬅️ Body: ${response.body}", wrapWidth: 1024);

      // CRITICAL: Check mounted after HTTP request
      if (!mounted) {
        print("⚠️ Widget unmounted after OTP verification response");
        return;
      }

      final Map<String, dynamic> data = jsonDecode(response.body);

      if (response.statusCode == 400) {
        showSnackbar(data["error"] ?? "Verification failed");
        return;
      }

      if (response.statusCode == 401) {
        showSnackbar("Session expired. Please log in again.");
        return;
      }

      // Check for both 200 and 201 status codes
      if (response.statusCode == 200 || response.statusCode == 201) {
        if (data.containsKey("access_token") && data.containsKey("token_id")) {
          String token = data["access_token"];

          int tokenId = data["token_id"];
          String userStatus = data["user_status"] ?? "new";

          // Store user data
          Map<String, dynamic> userData = data["user"] ?? {};
          String patientName = userData["fname"] ?? widget.name;
          int patientId = userData["patient_id"] ?? 0;

          print("✅ OTP Verified Successfully!");
          print("👤 User Status: $userStatus");

          // Store authentication data
          var userBox = await Hive.openBox('userBox');
          await userBox.put('authToken', token);
          print("🆔 Token ID: $tokenId");
          print("👤 User Status: $userStatus");
          print("👤 Patient Name: $patientName");
          print("🏥 Patient ID: $patientId");

          await userBox.put('tokenId', tokenId);
          await userBox.put('patientId', patientId);
          await userBox.put('patientName', patientName);
          await userBox.put('userStatus', userStatus);

          // Also store in SharedPreferences if needed
          await prefs.setString('authToken', token);
          await prefs.setInt('tokenId', tokenId);
          await prefs.setInt('patientId', patientId);
          await prefs.setString('patientName', patientName);
          await prefs.setString('userStatus', userStatus);

          if (!mounted) {
            print("⚠️ Widget unmounted after storing data");
            return;
          }

          // Handle doctor availability check and navigation
          await _handleDoctorAvailabilityAndNavigation(
            token: token,
            userStatus: userStatus,
            patientName: patientName,
          );
        } else {
          showSnackbar(
              "OTP verification failed: Missing access token or token_id");
        }
      } else {
        showSnackbar(
            data["message"] ?? "Verification failed (${response.statusCode})");
      }
    } catch (e) {
      print("❌ Error during OTP verification: $e");
      showSnackbar("Error: ${e.toString()}");
    } finally {
      // Safe setState in finally block
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // 🔧 SEPARATE METHOD TO HANDLE DOCTOR AVAILABILITY AND NAVIGATION
  Future<void> _handleDoctorAvailabilityAndNavigation({
    required String token,
    required String userStatus,
    required String patientName,
  }) async {
    if (!mounted) {
      print("⚠️ Widget unmounted before doctor availability check");
      return;
    }

    try {
      print("🔄 Checking doctor availability for user: $userStatus");

      bool isDoctorAvailable =
          await checkDoctorAvailability(token, widget.speciality);

      // CRITICAL: Check mounted after async operation
      if (!mounted) {
        print("⚠️ Widget unmounted after doctor availability check");
        return;
      }

      if (isDoctorAvailable) {
        // Doctor is available - proceed to payment
        print("✅ Doctor available - proceeding to payment");

        // Use different names based on user status
        String nameForPayment =
            userStatus == "existing" ? widget.name : patientName;

        // Show success message first
        showSnackbar("Doctor is available! Proceeding to payment...");

        // Navigate after a short delay to ensure snackbar is shown
        Timer(const Duration(milliseconds: 800), () {
          if (mounted) {
            navigateToPayment(
              name: nameForPayment,
              phoneNumber: widget.phoneNumber,
              token: token,
              price: widget.price,
              specialityId: widget.speciality,
            );
          }
        });
      } else {
        // No doctor available - show message and navigate to no doctor screen
        print("❌ No doctor available - showing message and redirecting");

        // Show the message
        showSnackbar("No doctors available for this speciality at the moment.");

        // Navigate after a longer delay to ensure user sees the message
        Timer(const Duration(seconds: 4), () {
          if (mounted) {
            navigateToNoDoctorScreen();
          }
        });
      }
    } catch (e) {
      print("❌ Error in doctor availability handling: $e");
      if (mounted) {
        showSnackbar("Error checking doctor availability. Please try again.");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset:
          true, // Changed to true to handle keyboard properly
      body: InactivityWrapper(
        enableInactivityDetection: true,
        child: GestureDetector(
          // Add GestureDetector to dismiss keyboard when tapping outside
          onTap: () {
            FocusScope.of(context).unfocus();
          },
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  // Add scrollable container
                  child: Container(
                    height: MediaQuery.of(context).size.height -
                        MediaQuery.of(context)
                            .viewInsets
                            .bottom, // Account for keyboard
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        width: 350,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: const [
                            BoxShadow(color: Colors.black12, blurRadius: 5)
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("Login",
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black)),
                                IconButton(
                                  icon: const Icon(
                                    Icons.close,
                                    color: Colors.red,
                                  ),
                                  onPressed: () {
                                    // Dismiss keyboard before showing dialog
                                    FocusScope.of(context).unfocus();

                                    showDialog(
                                      context: context,
                                      builder: (BuildContext context) {
                                        return Dialog(
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.all(16),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                /// **Title Row with Close Button**
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    const Text(
                                                      "Are you sure?",
                                                      style: TextStyle(
                                                        fontSize: 18,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    IconButton(
                                                      icon: const Icon(
                                                          Icons.close,
                                                          color: Colors.grey),
                                                      onPressed: () {
                                                        Navigator.of(context)
                                                            .pop(); // Close dialog
                                                      },
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 10),

                                                /// **Message Text**
                                                const Text(
                                                  "If you leave now, the information you have entered will be lost.",
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                      fontSize: 14,
                                                      color: Colors.black54),
                                                ),
                                                const SizedBox(height: 20),

                                                /// **Full-Width Quit Button**
                                                SizedBox(
                                                  width: double.infinity,
                                                  child: ElevatedButton(
                                                    onPressed: () {
                                                      // Dismiss keyboard before navigation
                                                      FocusScope.of(context)
                                                          .unfocus();

                                                      Navigator.of(context)
                                                          .pop(); // Close dialog
                                                      Navigator.of(context)
                                                          .pop(); // Navigate back
                                                      Navigator.of(context)
                                                          .pop(); // Navigate back
                                                      Navigator.of(context)
                                                          .pop(); // Navigate back
                                                    },
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                      backgroundColor: Colors
                                                          .red, // Button color
                                                      shape:
                                                          RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(5),
                                                      ),
                                                    ),
                                                    child: const Text(
                                                      "Yes, Quit",
                                                      style: TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 16),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                              ],
                            ),
                            const Divider(),
                            const SizedBox(height: 10),
                            const Row(
                              children: [
                                Text("We have sent an OTP on ",
                                    style: TextStyle(
                                        fontSize: 14, color: Colors.black)),
                              ],
                            ),
                            Row(
                              children: [
                                const Text("+91",
                                    style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black)),
                                Text(widget.phoneNumber,
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black)),
                                const SizedBox(width: 5),
                                GestureDetector(
                                  onTap: () => Navigator.pop(context),
                                  child: const Icon(
                                    Icons.edit,
                                    size: 18,
                                    color: Colors.black,
                                  ),
                                )
                              ],
                            ),
                            const SizedBox(height: 15),
                            TextField(
                              controller: otpController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'Enter OTP',
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                            const SizedBox(height: 15),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton(
                                  onPressed: canResendOtp ? resendOtp : null,
                                  child: Text(
                                    canResendOtp
                                        ? "Resend OTP"
                                        : "Resend OTP $countdownSeconds sec",
                                    style: TextStyle(
                                        color: canResendOtp
                                            ? Colors.blue
                                            : Colors.grey,
                                        fontSize: 12),
                                  ),
                                )
                              ],
                            ),
                            const SizedBox(height: 15),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: isLoading ? null : verifyOtp,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                ),
                                child: isLoading
                                    ? const CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2)
                                    : const Text(
                                        "Login",
                                        style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Only show banner when keyboard is not visible
              if (MediaQuery.of(context).viewInsets.bottom == 0)
                const BannerCarousel(),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    countdownTimer?.cancel();
    otpController.dispose();
    super.dispose();
  }
}
