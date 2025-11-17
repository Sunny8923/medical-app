import 'dart:async';
import 'package:flutter/material.dart';
import '../Connecting_screen/ConnectingScreen.dart';
import '../screen_saver/screen_saveradd.dart';
import '../topSection/topsection.dart';
import '../widgets/banner_carousel.dart';
import 'models/payment_models.dart';
import 'services/payment_services.dart';
import 'services/payment_timer_service.dart';
import 'widgets/payment_dialogs.dart';

class OldPaymentScreen extends StatefulWidget {
  final String token;
  final String name;
  final String phoneNumber;
  final String price;
  final String specialityId;

  const OldPaymentScreen({
    super.key,
    required this.token,
    required this.name,
    required this.phoneNumber,
    required this.price,
    required this.specialityId,
  });

  @override
  _OldPaymentScreenState createState() => _OldPaymentScreenState();
}

class _OldPaymentScreenState extends State<OldPaymentScreen> {
  late PaymentService _paymentService;
  late PaymentTimerService _timerService;

  late StreamSubscription<PaymentResponse> _paymentSubscription;
  late StreamSubscription<String> _errorSubscription;
  late StreamSubscription<void> _expirationSubscription;

  bool _isLoading = false;
  PaymentResponse? _currentPaymentData;
  String? _mappedSpecialityId;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  void _initializeServices() {
    _paymentService = PaymentService();
    _timerService = PaymentTimerService();

    _paymentSubscription = _paymentService.paymentStream.listen(
      _handlePaymentUpdate,
      onError: (error) => print("Payment stream error: $error"),
    );

    _errorSubscription = _paymentService.errorStream.listen(
      _handleError,
      onError: (error) => print("Error stream error: $error"),
    );

    _expirationSubscription = _timerService.expirationStream.listen(
      (_) => _handleTimerExpiration(),
    );
  }

  void _handlePaymentUpdate(PaymentResponse paymentData) {
    if (!mounted) return;

    setState(() {
      _currentPaymentData = paymentData;
    });

    if (paymentData.status == PaymentStatus.success) {
      _handlePaymentSuccess(paymentData);
    }
  }

  void _handleError(String error) {
    if (!mounted) return;

    _showErrorMessage(error);
  }

  void _handleTimerExpiration() {
    if (!mounted) return;

    PaymentDialogs.showExpirationDialog(
      context: context,
      onTryAgain: () => _generateQRCode(),
      onCancel: () => _navigateToHome(),
    );
  }

  Future<void> _generateQRCode() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _currentPaymentData = null;
      });
    }

    try {
      final paymentData = await _paymentService.generateQRCode(
        token: widget.token,
        specialityId: widget.specialityId,
      );

      if (mounted) {
        setState(() {
          _currentPaymentData = paymentData;
          _isLoading = false;
        });

        // Start timer and payment monitoring
        _timerService.startTimer();
        _paymentService.startPaymentStatusCheck(paymentData.qrCodeId!);

        // Show QR code dialog
        _showQRCodeDialog();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showErrorMessage("Failed to generate QR code: $e");
      }
    }
  }

  void _showQRCodeDialog() {
    if (_currentPaymentData?.qrCodeUrl == null) {
      _showErrorMessage("QR Code not available. Please generate again.");
      return;
    }

    PaymentDialogs.showQRCodeDialog(
      context: context,
      qrCodeUrl: _currentPaymentData!.qrCodeUrl!,
      timerStream: _timerService.timerStream,
      onClose: () {
        // Optional: Handle dialog close
      },
    );
  }

  Future<void> _handlePaymentSuccess(PaymentResponse paymentData) async {
    print("✅ Payment Successful! Processing...");

    try {
      // Stop all monitoring
      _timerService.stopTimer();
      _paymentService.stopPaymentMonitoring();

      // Verify payment
      bool verificationSuccess = await _paymentService.verifyPayment(
        token: widget.token,
        paymentId: paymentData.qrCodeId ?? '',
        razorpayOrderId: paymentData.razorpayOrderId ?? '',
        price: widget.price,
      );

      if (verificationSuccess) {
        // Get session ID
        String? sessionId = await _paymentService.getSessionId(
          token: widget.token,
          qrCodeId: paymentData.qrCodeId!,
        );

        // Navigate to connecting screen
        _navigateToConnectingScreen(sessionId ?? '');
        print("🔍 Session ID: $sessionId");
        print("🔍 QR Code ID: ${paymentData.qrCodeId}");
      } else {
        // Show pending payment dialog if verification failed
        PaymentDialogs.showPendingPaymentDialog(
          context: context,
          onGoBack: () => _navigateToHome(),
        );
      }
    } catch (e) {
      print('❌ Error handling payment success: $e');
      PaymentDialogs.showPendingPaymentDialog(
        context: context,
        onGoBack: () => _navigateToHome(),
      );
    }
  }

  void _navigateToConnectingScreen(String sessionId) {
    if (!mounted) return;

    print("🚀 Navigating to connecting screen");
    print("🔍 Session ID: $sessionId");
    print("🔍 Specialty ID: ${_mappedSpecialityId ?? widget.specialityId}");

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ConnectingScreen(
          token: widget.token,
          speciality: _mappedSpecialityId ?? widget.specialityId.trim(),
          sessionId: sessionId,
          qrCodeId: _currentPaymentData?.qrCodeId,
        ),
      ),
    );
  }

  void _navigateToHome() {
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
          builder: (context) => const ImageCarousel(reportUrl: 'xyz')),
    );
  }

  void _showErrorMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    print("🧹 Cleaning up payment screen resources");

    _paymentSubscription.cancel();
    _errorSubscription.cancel();
    _expirationSubscription.cancel();

    _paymentService.dispose();
    _timerService.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              children: [
                const TopSection(),
                _buildPaymentCard(screenWidth),
              ],
            ),
            const BannerCarousel(),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentCard(double screenWidth) {
    return Center(
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 4,
        margin: EdgeInsets.symmetric(
          horizontal: screenWidth * 0.05,
          vertical: 20,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(screenWidth),
              const SizedBox(height: 10),
              _buildDoctorAvatars(),
              const SizedBox(height: 10),
              _buildInfoRows(),
              const SizedBox(height: 20),
              _buildPatientNameField(),
              const SizedBox(height: 15),
              _buildFeeSection(),
              const SizedBox(height: 20),
              _buildPaymentButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(double screenWidth) {
    return Text(
      'Confirm & Pay',
      style: TextStyle(
        fontSize: screenWidth * 0.06,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildDoctorAvatars() {
    return Row(
      children: [
        ...List.generate(
            3,
            (index) => Padding(
                  padding: const EdgeInsets.only(right: 6.0),
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.grey[300],
                    backgroundImage:
                        AssetImage('assets/doctor/d${index + 1}.jpg'),
                    onBackgroundImageError: (_, __) {
                      debugPrint(
                          "Image assets/doctor/d${index + 1}.jpg not found");
                    },
                    child: ClipOval(
                      child: Image.asset(
                        'assets/doctor/d${index + 1}.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Image.asset(
                            'assets/doctor/placeholder.jpg',
                            fit: BoxFit.cover,
                          );
                        },
                      ),
                    ),
                  ),
                )),
        const CircleAvatar(
          radius: 20,
          backgroundColor: Colors.grey,
          child: Text(
            '+170',
            style: TextStyle(fontSize: 12, color: Colors.black),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRows() {
    return const Column(
      children: [
        Row(
          children: [
            Icon(Icons.lightbulb_outline, color: Colors.green, size: 20),
            SizedBox(width: 5),
            Expanded(
              child: Text(
                '93% of users found online consultation helpful',
                style: TextStyle(fontSize: 14),
                softWrap: true,
              ),
            ),
          ],
        ),
        SizedBox(height: 5),
        Row(
          children: [
            Icon(Icons.phone_android, color: Colors.green, size: 20),
            SizedBox(width: 5),
            Expanded(
              child: Text(
                'Consultation will happen only on mobile app',
                style: TextStyle(fontSize: 14),
                softWrap: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPatientNameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Patient Name',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: TextEditingController(text: widget.name),
          enabled: false,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }

  Widget _buildFeeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Final Fee',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        Text(
          '₹${widget.price}',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _timerService.isExpired
            ? null
            : (_currentPaymentData?.qrCodeUrl == null
                ? () => _generateQRCode()
                : () => _showQRCodeDialog()),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          padding: const EdgeInsets.symmetric(vertical: 14),
          disabledBackgroundColor: Colors.grey,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isLoading
            ? const CircularProgressIndicator(color: Colors.white)
            : Text(
                _timerService.isExpired
                    ? 'Payment Time Out'
                    : (_currentPaymentData?.qrCodeUrl == null
                        ? 'Generate Payment QR'
                        : 'View QR Code'),
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
      ),
    );
  }
}
