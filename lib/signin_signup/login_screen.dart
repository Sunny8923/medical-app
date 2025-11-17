import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../VideoCallDisaScreen/NoInternetScreen.dart';
import '../check connection/connectivityProvider.dart';
import '../screen_saver/screen_saveradd.dart';
import '../sliding_Card/Sliding_Card.dart';
import 'widgets/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _userIdController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // Timer variables
  Timer? _inactivityTimer;
  static const int _timeoutDuration = 60; // 1 minute in seconds
  int _remainingTime = _timeoutDuration;
  Timer? _countdownTimer;
  bool _showCountdown = false;

  @override
  void initState() {
    super.initState();
    _startInactivityTimer();
  }

  void _startInactivityTimer() {
    _cancelTimers();
    _remainingTime = _timeoutDuration;
    _showCountdown = false;

    _inactivityTimer = Timer(const Duration(seconds: _timeoutDuration), () {
      _navigateToImageCarousel();
    });

    // Start countdown in last 30 seconds
    Timer(Duration(seconds: _timeoutDuration - 30), () {
      if (mounted && !_showCountdown) {
        setState(() {
          _showCountdown = true;
          _remainingTime = 30;
        });
        _startCountdownTimer();
      }
    });
  }

  void _startCountdownTimer() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _remainingTime--;
        });

        if (_remainingTime <= 0) {
          timer.cancel();
        }
      } else {
        timer.cancel();
      }
    });
  }

  void _resetInactivityTimer() {
    if (mounted) {
      _startInactivityTimer();
    }
  }

  void _cancelTimers() {
    _inactivityTimer?.cancel();
    _countdownTimer?.cancel();
  }

  void _navigateToImageCarousel() {
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => const ImageCarousel(reportUrl: 'xyz')),
      );
    }
  }

  Future<void> _sendOtp() async {
    _resetInactivityTimer(); // Reset timer on user activity

    final String phone = _userIdController.text.trim();
    if (phone.isEmpty) {
      UIHelper.showSnackBar(context, "Please enter your phone number");
      return;
    }

    setState(() => _isLoading = true);

    final result = await AuthenticationService.sendOtp(phone);

    setState(() => _isLoading = false);

    if (context.mounted) {
      UIHelper.showSnackBar(context, result.message);
    }
  }

  Future<void> _verifyOtpAndLogin() async {
    _resetInactivityTimer(); // Reset timer on user activity

    if (!_formKey.currentState!.validate()) return;

    final String phone = _userIdController.text.trim();
    final String otp = _passwordController.text.trim();

    setState(() => _isLoading = true);

    final result = await AuthenticationService.verifyOtpAndLogin(phone, otp);

    setState(() => _isLoading = false);

    if (result.isSuccess) {
      print("response body $result");
      _cancelTimers(); // Cancel timers on successful login
      if (context.mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => const ImageCarousel(reportUrl: 'xyz')),
        );
      }
    } else {
      if (context.mounted) {
        UIHelper.showSnackBar(context, result.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isConnected = Provider.of<ConnectivityProvider>(context).isConnected;

    if (!isConnected) {
      return const NoInternetScreen();
    }

    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: SafeArea(
        child: GestureDetector(
          // Reset timer on any screen interaction
          onTap: _resetInactivityTimer,
          onPanDown: (_) => _resetInactivityTimer(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 50),

                  // Countdown timer display
                  if (_showCountdown)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.shade300),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.timer,
                              color: Colors.orange.shade700, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Auto-login in ${_remainingTime}s',
                            style: TextStyle(
                              color: Colors.orange.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),

                  Image.asset(
                    'assets/btclogo.png',
                    height: 90,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Welcome Back',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () {
                      _resetInactivityTimer(); // Reset timer on bypass tap
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const SpecialitiesScreen()),
                      );
                    },
                    child: Text(
                      'bypass',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Sign in to your account',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 40),
                  // Phone field
                  Container(
                    decoration: UIHelper.getBoxDecoration(),
                    child: TextFormField(
                      controller: _userIdController,
                      keyboardType: TextInputType.number,
                      onChanged: (_) =>
                          _resetInactivityTimer(), // Reset timer on typing
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      decoration: UIHelper.getInputDecoration(
                          'Enter Number', Icons.phone),
                      validator: FormValidators.validatePhoneNumber,
                    ),
                  ),
                  const SizedBox(height: 30),
                  // OTP field
                  Container(
                    decoration: UIHelper.getBoxDecoration(),
                    child: TextFormField(
                      controller: _passwordController,
                      keyboardType: TextInputType.number,
                      onChanged: (_) =>
                          _resetInactivityTimer(), // Reset timer on typing
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration:
                          UIHelper.getInputDecoration('Enter OTP', Icons.sms),
                      validator: FormValidators.validateOtp,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: _isLoading ? null : _sendOtp,
                    child: const Text('Get OTP',
                        style: TextStyle(color: Colors.red)),
                  ),
                  const SizedBox(height: 10),
                  // Login button
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _verifyOtpAndLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator(
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            )
                          : const Text(
                              'LOGIN',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _cancelTimers();
    _userIdController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}

class UIHelper {
  static InputDecoration getInputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.red),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  static BoxDecoration getBoxDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: Colors.grey.withAlpha((0.1 * 255).toInt()),
          spreadRadius: 1,
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  static void showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

class FormValidators {
  static String? validatePhoneNumber(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your number';
    } else if (value.length != 10) {
      return 'Number must be 10 digits';
    }
    return null;
  }

  static String? validateOtp(String? value) {
    return value == null || value.isEmpty ? 'Please enter otp' : null;
  }
}
