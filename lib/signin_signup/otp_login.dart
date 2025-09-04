import 'dart:async';
import 'dart:convert';
import 'package:PatientTabletApp/sliding_Card/Sliding_Card.dart';
import 'package:PatientTabletApp/widgets/banner_carousel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../APIServices/base_api.dart';
import '../topSection/topsection.dart';
import 'package:url_launcher/url_launcher.dart';

import 'otp_verification_screen.dart';

class OtpLoginScreen extends StatefulWidget {
  final String speciality;
  final String price;

  const OtpLoginScreen(
      {super.key, required this.speciality, required this.price});

  @override
  _OtpLoginScreenState createState() => _OtpLoginScreenState();
}

class _OtpLoginScreenState extends State<OtpLoginScreen> {
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController ageController = TextEditingController();

  // Add form key for validation
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  bool isLoading = false;
  bool _isChecked = false;
  String selectedGender = '';

  // Add validation flags
  bool _nameValidated = false;
  bool _phoneValidated = false;
  bool _ageValidated = false;
  bool _genderValidated = false;
  bool _termsValidated = false;

  void _showTermsDialog() async {
    bool? result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        content: const SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.all(8.0),
            child: Text(
              'By proceeding, I confirm that I am voluntarily opting for a telemedicine consultation.\n\n'
              'I understand that this consultation will be conducted via video conferencing with a Registered Medical Practitioner (RMP). '
              'I acknowledge the limitations of telemedicine, including the absence of a physical examination, and I consent to receive medical advice and prescriptions electronically.\n\n'
              'I am aware that my medical information will be kept confidential in accordance with applicable laws and regulations.',
              style: TextStyle(fontSize: 16, height: 1.5),
            ),
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              elevation: 4,
              backgroundColor: Colors.blue,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.of(context).pop(true);
              Future.delayed(const Duration(milliseconds: 200), () {
                setState(() {
                  _isChecked = true;
                  _termsValidated = true;
                  _validate();
                });
              });
            },
            child: const Text(
              'Proceed to Consultation',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (result != true) {
      setState(() {
        _isChecked = false;
        _termsValidated = true; // Mark as validated to show error
      });
    }
  }

  void _validate() async {
    setState(() {
      _nameValidated = true;
      _phoneValidated = true;
      _ageValidated = true;
      _genderValidated = true;
      _termsValidated = true;
    });

    if (_formKey.currentState!.validate() &&
        selectedGender.isNotEmpty &&
        _isChecked) {
      await sendOtp();
    }
  }

  Future<void> sendOtp() async {
    final phoneNumber = phoneController.text.trim();
    final name = nameController.text.trim();
    final age = ageController.text.trim();

    var sessionBox = await Hive.openBox('sessionBox');
    final sessionCookie = sessionBox.get('session_cookie');

    setState(() => isLoading = true);
    try {
      final response = await http.post(
        Uri.parse("$baseapi/tab/tab-signup"),
        headers: {
          "Content-Type": "application/x-www-form-urlencoded",
          if (sessionCookie != null) "Cookie": sessionCookie,
        },
        body: {
          "fullname": name,
          "number": phoneNumber,
          "user_type": "3",
          "age": age,
          "gender": selectedGender.toLowerCase(),
          "consent": _isChecked.toString(),
        },
      );

      final data = jsonDecode(response.body);
      print(response.body);
      print("Response Status Code: ${response.statusCode}");
      print("Response Body: ${response.body}");

      print("----- 📤 SENDING OTP REQUEST -----");
      print("➡️ URL: $baseapi/tab/tab-signup");
      print("----- 📥 RESPONSE RECEIVED -----");
      print("⬅️ Status Code: ${response.statusCode}");
      print("⬅️ Headers: ${response.headers}");
      debugPrint("⬅️ Body: ${response.body}", wrapWidth: 1024);

      // Store session cookie from response
      String? setCookie = response.headers['set-cookie'];
      print("Storing session cookie: $setCookie");
      await sessionBox.put('session_cookie', setCookie);

      // Check if widget is still mounted before proceeding
      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Navigate to OTP Verification Screen
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => OtpVerificationScreen(
              phoneNumber: phoneNumber,
              speciality: widget.speciality,
              price: widget.price,
              name: name,
              showSuccessMessage: true,
            ),
          ),
        );
      } else {
        if (mounted) {
          showSnackbar(data["message"] ?? 'Failed to send OTP');
        }
      }
    } catch (e) {
      if (mounted) {
        showSnackbar('Error: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void showSnackbar(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  void _openTerms() async {
    final Uri url =
        Uri.parse('https://bharatteleclinic.co/company/terms_condition');
    if (!await launchUrl(url, mode: LaunchMode.inAppWebView)) {
      throw Exception('Could not launch $url');
    }
  }

  void _openPrivacy() async {
    final Uri url = Uri.parse('https://bharatteleclinic.co/company/privacy');
    if (!await launchUrl(url, mode: LaunchMode.inAppWebView)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(
                      left: 20,
                      right: 20,
                      top: 30,
                      bottom: 120,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const TopSection(),
                        const Padding(
                          padding: EdgeInsets.all(10.0),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Consult with Doctor",
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  "Speciality",
                                  style: TextStyle(fontSize: 15),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle,
                                    color: Color(0xFF204496),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    widget.speciality,
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black),
                                  ),
                                ],
                              ),
                              Text(
                                widget.price,
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Patient Name Field with Validation
                        TextFormField(
                          controller: nameController,
                          keyboardType: TextInputType.name,
                          autocorrect: false,
                          enableSuggestions: false,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'[a-zA-Z\s]')),
                          ],
                          validator: (value) {
                            if (!_nameValidated) return null;
                            if (value == null || value.trim().isEmpty) {
                              return 'Patient name is required';
                            }
                            if (value.trim().length < 2) {
                              return 'Name must be at least 2 characters';
                            }
                            return null;
                          },
                          decoration: InputDecoration(
                            labelText: 'Patient Name',
                            hintText: 'Enter patient name for prescription',
                            hintStyle: const TextStyle(
                                fontSize: 10, color: Colors.grey),
                            floatingLabelBehavior: FloatingLabelBehavior.auto,
                            border: const OutlineInputBorder(),
                            focusedBorder: const OutlineInputBorder(
                              borderSide: BorderSide(
                                  color: Color(0xFF204496), width: 2),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: _nameValidated &&
                                        (nameController.text.trim().isEmpty ||
                                            nameController.text.trim().length <
                                                2)
                                    ? Colors.red
                                    : Colors.grey,
                                width: 1,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Mobile Number Field with Validation
                        TextFormField(
                          controller: phoneController,
                          keyboardType: TextInputType.number,
                          autocorrect: false,
                          enableSuggestions: false,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          validator: (value) {
                            if (!_phoneValidated) return null;
                            if (value == null || value.isEmpty) {
                              return 'Mobile number is required';
                            }
                            if (value.length != 10) {
                              return 'Mobile number must be exactly 10 digits';
                            }
                            return null;
                          },
                          decoration: InputDecoration(
                            labelText: 'Mobile Number',
                            hintText: 'eg.0123456789',
                            hintStyle: const TextStyle(
                                fontSize: 10, color: Colors.grey),
                            floatingLabelBehavior: FloatingLabelBehavior.auto,
                            border: const OutlineInputBorder(),
                            focusedBorder: const OutlineInputBorder(
                              borderSide: BorderSide(
                                  color: Color(0xFF204496), width: 2),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: _phoneValidated &&
                                        (phoneController.text.isEmpty ||
                                            phoneController.text.length != 10)
                                    ? Colors.red
                                    : Colors.grey,
                                width: 1,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Age and Gender Row
                        Row(
                          children: [
                            // Age Field with Validation
                            Expanded(
                              flex: 1,
                              child: TextFormField(
                                controller: ageController,
                                keyboardType: TextInputType.number,
                                autocorrect: false,
                                enableSuggestions: false,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(3),
                                ],
                                validator: (value) {
                                  if (!_ageValidated) return null;
                                  if (value == null || value.isEmpty) {
                                    return 'Age is required';
                                  }
                                  final age = int.tryParse(value);
                                  if (age == null) {
                                    return 'Invalid age';
                                  }
                                  if (age <= 0 || age > 120) {
                                    return 'Age: 1-120';
                                  }
                                  return null;
                                },
                                decoration: InputDecoration(
                                  labelText: 'Age',
                                  hintText: 'Enter age',
                                  hintStyle: const TextStyle(
                                      fontSize: 10, color: Colors.grey),
                                  floatingLabelBehavior:
                                      FloatingLabelBehavior.auto,
                                  border: const OutlineInputBorder(),
                                  focusedBorder: const OutlineInputBorder(
                                    borderSide: BorderSide(
                                        color: Color(0xFF204496), width: 2),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                      color: _ageValidated &&
                                              (ageController.text.isEmpty ||
                                                  int.tryParse(
                                                          ageController.text) ==
                                                      null ||
                                                  int.tryParse(ageController
                                                          .text)! <=
                                                      0 ||
                                                  int.tryParse(
                                                          ageController.text)! >
                                                      120)
                                          ? Colors.red
                                          : Colors.grey,
                                      width: 1,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(width: 15),

                            // Gender Dropdown with Validation
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  DropdownButtonFormField<String>(
                                    value: selectedGender.isEmpty
                                        ? null
                                        : selectedGender,
                                    decoration: InputDecoration(
                                      labelText: 'Gender',
                                      floatingLabelBehavior:
                                          FloatingLabelBehavior.auto,
                                      border: const OutlineInputBorder(),
                                      focusedBorder: const OutlineInputBorder(
                                        borderSide: BorderSide(
                                            color: Color(0xFF204496), width: 2),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderSide: BorderSide(
                                          color: _genderValidated &&
                                                  selectedGender.isEmpty
                                              ? Colors.red
                                              : Colors.grey,
                                          width: 1,
                                        ),
                                      ),
                                    ),
                                    hint: const Text(
                                      'Select Gender',
                                      style: TextStyle(
                                          fontSize: 12, color: Colors.grey),
                                    ),
                                    items: ['Male', 'Female', 'Other']
                                        .map((String gender) {
                                      return DropdownMenuItem<String>(
                                        value: gender,
                                        child: Text(gender),
                                      );
                                    }).toList(),
                                    onChanged: (String? newValue) {
                                      setState(() {
                                        selectedGender = newValue ?? '';
                                      });
                                    },
                                  ),
                                  if (_genderValidated &&
                                      selectedGender.isEmpty)
                                    const Padding(
                                      padding:
                                          EdgeInsets.only(left: 12, top: 5),
                                      child: Text(
                                        'Please select gender',
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Terms and Conditions Checkbox with Validation
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Checkbox(
                                  value: _isChecked,
                                  onChanged: (_) {
                                    _showTermsDialog();
                                  },
                                  activeColor: Colors.black,
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Accept',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.w500,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Wrap(
                                        children: [
                                          const Text(
                                            'By logging in, you agree to our ',
                                            style:
                                                TextStyle(color: Colors.grey),
                                          ),
                                          GestureDetector(
                                            onTap: _openTerms,
                                            child: const Text(
                                              'Terms and Conditions',
                                              style: TextStyle(
                                                color: Colors.grey,
                                                decoration:
                                                    TextDecoration.underline,
                                              ),
                                            ),
                                          ),
                                          const Text(
                                            ' & ',
                                            style:
                                                TextStyle(color: Colors.grey),
                                          ),
                                          GestureDetector(
                                            onTap: _openPrivacy,
                                            child: const Text(
                                              'Privacy Policy',
                                              style: TextStyle(
                                                color: Colors.grey,
                                                decoration:
                                                    TextDecoration.underline,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (_termsValidated && !_isChecked)
                              const Padding(
                                padding: EdgeInsets.only(left: 12, top: 5),
                                child: Text(
                                  'Please accept the terms and conditions',
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Continue and Cancel Buttons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Continue Button
                            Expanded(
                              child: ElevatedButton(
                                onPressed: isLoading ? null : _validate,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: isLoading
                                    ? const CircularProgressIndicator(
                                        color: Colors.white)
                                    : const Text(
                                        'Continue',
                                        style: TextStyle(
                                            fontSize: 16,
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold),
                                      ),
                              ),
                            ),

                            const SizedBox(width: 10),

                            // Cancel Button
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  showDialog(
                                    context: context,
                                    builder: (BuildContext context) {
                                      return AlertDialog(
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        title: const Text(
                                          "Cancel Confirmation",
                                          style: TextStyle(
                                              fontWeight: FontWeight.bold),
                                        ),
                                        content: const Text(
                                          "Are you sure you want to cancel? Your progress will not be saved.",
                                          style:
                                              TextStyle(color: Colors.black87),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.of(context).pop(),
                                            child: const Text(
                                              "Stay",
                                              style: TextStyle(
                                                  color: Colors.green,
                                                  fontSize: 16),
                                            ),
                                          ),
                                          ElevatedButton(
                                            onPressed: () {
                                              Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                      builder: (context) =>
                                                          const SpecialitiesScreen()));
                                            },
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.red,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(5),
                                              ),
                                            ),
                                            child: const Text(
                                              "Cancel",
                                              style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 16),
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Cancel',
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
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
              ),
              // Banner Carousel at bottom - fixed position
              const BannerCarousel(),
            ],
          ),
        ),
          );
  }

  @override
  void dispose() {
    phoneController.dispose();
    nameController.dispose();
    ageController.dispose();
    super.dispose();
  }
}
