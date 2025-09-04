import 'dart:convert';
import 'package:PatientTabletApp/Paymentgetway/payment_screen.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../APIServices/base_api.dart';
import '../Connecting_screen/ConnectingScreen.dart';
import '../widgets/banner_carousel.dart';

class VideoCallDisconnectedScreen extends StatefulWidget {
  final String token;
  final String patientName;
  final String speciality;
  final String phoneNumber;
  final Map<String, dynamic>? doctorDetails;
  final String? sessionId;
  final String? price;

  const VideoCallDisconnectedScreen({
    super.key,
    required this.token,
    required this.patientName,
    required this.speciality,
    required this.phoneNumber,
    this.doctorDetails,
    this.sessionId,
    this.price,
  });

  @override
  State<VideoCallDisconnectedScreen> createState() =>
      _VideoCallDisconnectedScreenState();
}

class _VideoCallDisconnectedScreenState
    extends State<VideoCallDisconnectedScreen> {
  bool _isRetrying = false;
  bool _isLoadingDoctorData = true;
  double? _currentLatitude;
  double? _currentLongitude;

  // Data from get_last_connected_doctor API
  Map<String, dynamic>? _lastConnectedDoctor;
  String? _fetchedSessionId;
  bool _drugListProvided = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await Future.wait([
      _getCurrentLocation(),
      _fetchLastConnectedDoctor(),
    ]);
  }

  // Fetch last connected doctor details
  Future<void> _fetchLastConnectedDoctor() async {
    print('\n=== Fetching Last Connected Doctor ===');

    try {
      final Uri apiUrl =
          Uri.parse('$baseapi/patient/get_last_connected_doctor');
      print('API URL: $apiUrl');

      final response = await http.get(
        apiUrl,
        headers: {
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      print('Response Status Code: ${response.statusCode}');
      print('Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);

        setState(() {
          _lastConnectedDoctor = responseData;
          _fetchedSessionId = responseData['session_id']?.toString();
          _drugListProvided = responseData['drug_list_provided'] ?? false;
          _isLoadingDoctorData = false;
        });

        print('Fetched Session ID: $_fetchedSessionId');
        print('Drug List Provided: $_drugListProvided');
        print('Doctor Details: $_lastConnectedDoctor');
      } else {
        print('Failed to fetch last connected doctor');
        setState(() {
          _isLoadingDoctorData = false;
        });
      }
    } catch (e) {
      print('ERROR fetching last connected doctor: $e');
      setState(() {
        _isLoadingDoctorData = false;
      });
    }
  }

  Future<void> _getCurrentLocation() async {
    print('=== Getting Current Location ===');
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      print('Initial permission status: $permission');

      if (permission == LocationPermission.denied) {
        print('Permission denied, requesting permission...');
        permission = await Geolocator.requestPermission();
        print('New permission status: $permission');
      }

      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        print('Permission granted, getting position...');
        Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        setState(() {
          _currentLatitude = position.latitude;
          _currentLongitude = position.longitude;
        });
        print(
            'Location obtained - Lat: $_currentLatitude, Long: $_currentLongitude');
      }
    } catch (e) {
      print('ERROR getting location: $e');
    }
  }

  // Retry same doctor API call
  Future<void> _retrySameDoctor() async {
    print('\n=== Starting Retry Same Doctor Process ===');

    final sessionId = _fetchedSessionId ?? widget.sessionId;
    print('Using Session ID: $sessionId');

    if (_isRetrying || sessionId == null) {
      print('BLOCKED: Already retrying or no session ID');
      if (sessionId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No previous session found'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    setState(() {
      _isRetrying = true;
    });

    try {
      final Map<String, String> requestBody = {
        'session_id': sessionId,
        if (_currentLatitude != null) 'latitude': _currentLatitude.toString(),
        if (_currentLongitude != null)
          'longitude': _currentLongitude.toString(),
      };

      final Uri apiUrl =
          Uri.parse('$baseapi/patient/retry_same_doctor_consultation');

      print('API URL: $apiUrl');
      print('Request Body: $requestBody');

      final response = await http.post(
        apiUrl,
        headers: {
          'Authorization': 'Bearer ${widget.token}',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: requestBody,
      );

      print('Response Status Code: ${response.statusCode}');
      print('Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(responseData['message'] ?? 'Connecting to doctor...'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ConnectingScreen(
              token: widget.token,
              sessionId: sessionId,
              // doctorDetails: _lastConnectedDoctor ?? widget.doctorDetails,
              speciality:
                  _lastConnectedDoctor?['speciality'] ?? widget.speciality,
              qrCodeId: _lastConnectedDoctor?['qrCodeId'] ?? '',
            ),
          ),
        );
      } else {
        final errorData = json.decode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorData['error'] ??
                errorData['message'] ??
                'Failed to retry consultation'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('EXCEPTION in _retrySameDoctor: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Network error. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isRetrying = false;
      });
    }
  }

  void _startNewConsultation() {
    print('\n=== Starting New Consultation ===');
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentScreen(
          name: widget.patientName,
          phoneNumber: widget.phoneNumber,
          token: widget.token,
          price: widget.price ?? '',
          specialityId: widget.speciality,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;
    final showRetryCard = !_drugListProvided && _fetchedSessionId != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: Column(
          children: [
            // Main content area
            Expanded(
              child: _isLoadingDoctorData
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF243B6D),
                      ),
                    )
                  : SingleChildScrollView(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: isTablet ? 40 : 20,
                          vertical: 20,
                        ),
                        child: Column(
                          children: [
                            const SizedBox(height: 40),

                            // Action Cards
                            if (showRetryCard)
                              _buildTwoCardLayout(isTablet)
                            else
                              _buildSingleCardLayout(isTablet),

                            const SizedBox(height: 30),

                            // Status Indicator
                            _buildStatusIndicator(isTablet),

                            // Add bottom padding to prevent content from sticking to banner
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
            ),
            // Banner Carousel at the bottom
            const BannerCarousel(),
          ],
        ),
      ),
    );
  }

  Widget _buildTwoCardLayout(bool isTablet) {
    return Row(
      children: [
        Expanded(
          child: _buildActionCard(
            title: 'Resume Consultation',
            subtitle:
                'with ${_lastConnectedDoctor?['full_name'] ?? 'Previous Doctor'}',
            description:
                _lastConnectedDoctor?['speciality'] ?? 'Continue your session',
            icon: Icons.replay,
            iconColor: Colors.orange,
            buttonText: 'Call Now',
            buttonColor: Colors.orange,
            onPressed: _retrySameDoctor,
            isLoading: _isRetrying,
            isTablet: isTablet,
          ),
        ),
        SizedBox(width: isTablet ? 20 : 15),
        Expanded(
          child: _buildActionCard(
            title: 'New Consultation',
            subtitle: 'Connect with a new doctor',
            description: 'Standard fees apply',
            icon: Icons.add_ic_call,
            iconColor: Colors.blue,
            buttonText: 'Start New',
            buttonColor: Colors.blue,
            onPressed: _startNewConsultation,
            isLoading: false,
            isTablet: isTablet,
          ),
        ),
      ],
    );
  }

  Widget _buildSingleCardLayout(bool isTablet) {
    return Center(
      child: SizedBox(
        width: isTablet ? 400 : double.infinity,
        child: _buildActionCard(
          title: 'New Consultation',
          subtitle: 'Connect with a doctor',
          description: 'Get instant medical consultation',
          icon: Icons.add_ic_call,
          iconColor: Colors.blue,
          buttonText: 'Start Consultation',
          buttonColor: Colors.blue,
          onPressed: _startNewConsultation,
          isLoading: false,
          isTablet: isTablet,
        ),
      ),
    );
  }

  Widget _buildActionCard({
    required String title,
    required String subtitle,
    required String description,
    required IconData icon,
    required Color iconColor,
    required String buttonText,
    required Color buttonColor,
    required VoidCallback onPressed,
    required bool isLoading,
    required bool isTablet,
  }) {
    return Container(
      padding: EdgeInsets.all(isTablet ? 25 : 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(isTablet ? 20 : 15),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: isTablet ? 40 : 30,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: TextStyle(
              fontSize: isTablet ? 18 : 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: isTablet ? 16 : 14,
              fontWeight: FontWeight.w500,
              color: Colors.black54,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(
              fontSize: isTablet ? 14 : 12,
              color: Colors.black45,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 25),
          SizedBox(
            width: double.infinity,
            height: isTablet ? 50 : 45,
            child: ElevatedButton(
              onPressed: isLoading ? null : onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: buttonColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      buttonText,
                      style: TextStyle(
                        fontSize: isTablet ? 16 : 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator(bool isTablet) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.1),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Doctors Available',
            style: TextStyle(
              fontSize: isTablet ? 14 : 12,
              color: Colors.green,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
// import 'dart:convert';
//
// import 'package:PatientTabletApp/topSection/topsection.dart';
// import 'package:flutter/material.dart';
// import 'package:geolocator/geolocator.dart';
// import 'package:http/http.dart' as http;
// import '../APIServices/base_api.dart';
//
//
// class VideoCallDisconnectedScreen extends StatefulWidget {
//   final String token;
//   final Map<String, dynamic>? doctorDetails; // Made nullable
//   final String sessionId;
//   const VideoCallDisconnectedScreen({
//     super.key,
//
//     required this.token,
//     required this.doctorDetails,
//     required this.sessionId, required String patientName, required String speciality, required String phoneNumber,
//
//
//   });
//
//   @override
//   State<VideoCallDisconnectedScreen> createState() => _VideoCallDisconnectedScreenState();
// }
//
// class _VideoCallDisconnectedScreenState extends State<VideoCallDisconnectedScreen> {
//
//   bool _isRetrying = false;
//   double? _currentLatitude;
//   double? _currentLongitude;
//
//   @override
//   void initState() {
//     super.initState();
//     _getCurrentLocation();
//   }
//   Future<void> _getCurrentLocation() async {
//     try {
//       LocationPermission permission = await Geolocator.checkPermission();
//       if (permission == LocationPermission.denied) {
//         permission = await Geolocator.requestPermission();
//       }
//
//       if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
//         Position position = await Geolocator.getCurrentPosition(
//           desiredAccuracy: LocationAccuracy.high,
//         );
//         setState(() {
//           _currentLatitude = position.latitude;
//           _currentLongitude = position.longitude;
//         });
//       }
//     } catch (e) {
//       print('Error getting location: $e');
//     }
//   }
//
//
//   // Retry same doctor API call
//   Future<void> _retrySameDoctor() async {
//     if (_isRetrying) return;
//
//     setState(() {
//       _isRetrying = true;
//     });
//
//     try {
//       final response = await http.post(
//         Uri.parse('$baseapi/patient/retry_same_doctor_consultation'),
//         headers: {
//           'Authorization': 'Bearer ${widget.token}',
//           'Content-Type': 'application/x-www-form-urlencoded',
//         },
//         body: {
//           'session_id': widget.sessionId,
//           'latitude': _currentLatitude?.toString(),
//           'longitude': _currentLongitude?.toString(),
//         },
//       );
//
//       if (response.statusCode == 200) {
//         final responseData = json.decode(response.body);
//
//         // Show success message
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(responseData['message'] ?? 'Doctor re-notified successfully'),
//             backgroundColor: Colors.green,
//           ),
//         );
//
//         // You can navigate to waiting screen or update UI as needed
//         // For example, you might want to navigate back to a waiting screen
//         // Navigator.of(context).pushReplacement(
//         //   MaterialPageRoute(
//         //     builder: (context) => WaitingScreen(sessionId: widget.sessionId),
//         //   ),
//         // );
//
//       } else {
//         // Show error message
//         final errorData = json.decode(response.body);
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(errorData['message'] ?? 'Failed to retry consultation'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } catch (e) {
//       print('Error retrying same doctor: $e');
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text('Network error. Please try again.'),
//           backgroundColor: Colors.red,
//         ),
//       );
//     } finally {
//       setState(() {
//         _isRetrying = false;
//       });
//     }
//   }
//
//
//   @override
//   Widget build(BuildContext context) {
//     final screenWidth = MediaQuery.of(context).size.width;
//     final screenHeight = MediaQuery.of(context).size.height;
//     final isTablet = screenWidth > 800;
//     final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
//
//     return Scaffold(
//       body: SafeArea(
//         child: Column(
//           children: [
//             const SizedBox(height: 15),
//             const TopSection(),
//             const SizedBox(height: 10),
//
//             // Header text with better responsive sizing
//             Padding(
//               padding: EdgeInsets.only(
//                 top: screenHeight * (isTablet ? 0.06 : 0.08),
//                 bottom: screenHeight * (isTablet ? 0.03 : 0.04),
//                 left: 20,
//                 right: 20,
//               ),
//               child: Column(
//                 children: [
//                   Text(
//                     'WELCOME BACK',
//                     style: TextStyle(
//                       fontSize: isTablet ? 28 : screenWidth * 0.05,
//                       fontWeight: FontWeight.w400,
//                       color: Colors.black,
//                     ),
//                     textAlign: TextAlign.center,
//                   ),
//                   Text(
//                     'Please choose from option below',
//                     style: TextStyle(
//                       fontSize: isTablet ? 28 : screenWidth * 0.05,
//                       fontWeight: FontWeight.w400,
//                       color: Colors.black,
//                     ),
//                     textAlign: TextAlign.center,
//                   ),
//                 ],
//               ),
//             ),
//
//             // Main content area
//             Expanded(
//               child: Container(
//                 width: double.infinity,
//                 margin: EdgeInsets.symmetric(
//                   horizontal: isTablet ? 40 : screenWidth * 0.05,
//                 ),
//                 decoration: BoxDecoration(
//                   color: const Color(0xFFF3F3F3),
//                   borderRadius: BorderRadius.circular(16),
//                 ),
//                 child: Padding(
//                   padding: EdgeInsets.all(isTablet ? 24 : screenWidth * 0.04),
//                   child: isLandscape && isTablet
//                       ? _buildLandscapeLayout(context, screenWidth, screenHeight, isTablet)
//                       : _buildPortraitLayout(context, screenWidth, screenHeight, isTablet),
//                 ),
//               ),
//             ),
//
//             SizedBox(height: screenHeight * (isTablet ? 0.09 : 0.11)),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildPortraitLayout(BuildContext context, double screenWidth, double screenHeight, bool isTablet) {
//     return Row(
//       children: [
//         // Doctor card
//         Expanded(
//           child: _buildDoctorCard(context, screenWidth, screenHeight, isTablet),
//         ),
//         SizedBox(width: isTablet ? 20 : screenWidth * 0.03),
//         // Support card
//         Expanded(
//           child: _buildSupportCard(context, screenWidth, screenHeight, isTablet),
//         ),
//       ],
//     );
//   }
//
//   Widget _buildLandscapeLayout(BuildContext context, double screenWidth, double screenHeight, bool isTablet) {
//     return Row(
//       children: [
//         // Doctor card - wider in landscape
//         Expanded(
//           flex: 2,
//           child: _buildDoctorCard(context, screenWidth, screenHeight, isTablet),
//         ),
//         const SizedBox(width: 20),
//         // Support card - wider in landscape
//         Expanded(
//           flex: 2,
//           child: _buildSupportCard(context, screenWidth, screenHeight, isTablet),
//         ),
//       ],
//     );
//   }
//
//   Widget _buildDoctorCard(BuildContext context, double screenWidth, double screenHeight, bool isTablet) {
//     return Container(
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(12),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.05),
//             blurRadius: 8,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Padding(
//         padding: EdgeInsets.all(isTablet ? 20 : screenWidth * 0.04),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.center,
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             // Status text
//             Text(
//               'In progress call again',
//               style: TextStyle(
//                 fontSize: isTablet ? 16 : screenWidth * 0.032,
//                 color: Colors.black87,
//                 fontWeight: FontWeight.w400,
//               ),
//               textAlign: TextAlign.center,
//             ),
//             SizedBox(height: isTablet ? 20 : screenHeight * 0.025),
//
//             // Icon container with better tablet sizing
//             Container(
//               width: isTablet ? 120 : screenWidth * 0.25,
//               height: isTablet ? 120 : screenWidth * 0.25,
//               decoration: BoxDecoration(
//                 color: const Color(0xFFE0E0E0),
//                 borderRadius: BorderRadius.circular(20),
//               ),
//               child: Center(
//                 child: Container(
//                   width: isTablet ? 60 : screenWidth * 0.12,
//                   height: isTablet ? 60 : screenWidth * 0.12,
//                   decoration: const BoxDecoration(
//                     color: Colors.grey,
//                     shape: BoxShape.circle,
//                   ),
//                   child: Icon(
//                     Icons.person,
//                     color: Colors.white,
//                     size: isTablet ? 32 : screenWidth * 0.07,
//                   ),
//                 ),
//               ),
//             ),
//
//             SizedBox(height: isTablet ? 20 : screenHeight * 0.025),
//
//             // Doctor info
//             Text(
//               widget.doctorDetails?['full_name'] ?? 'Dr. Unknown',
//               style: TextStyle(
//                 fontSize: isTablet ? 18 : screenWidth * 0.035,
//                 fontWeight: FontWeight.w500,
//                 color: Colors.black,
//               ), textAlign: TextAlign.center,
//
//             ),
//             SizedBox(height: isTablet ? 8 : screenHeight * 0.005),
//             Text(
//               '${widget.doctorDetails?['qualification'] ?? ''}, ${widget.doctorDetails?['speciality'] ?? ''}',
//               style: TextStyle(
//                 fontSize: isTablet ? 14 : screenWidth * 0.03,
//                 color: Colors.black54,
//               ), textAlign: TextAlign.center,
//
//             ),
//
//             const Spacer(),
//
//             // Call Now button (Red)
//             SizedBox(
//               width: double.infinity,
//               height: isTablet ? 60 : 50,
//               child: ElevatedButton(
//                 onPressed: _isRetrying ? null : _retrySameDoctor,
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: const Color(0xFF243B6D),
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                 ),
//                 child: _isRetrying
//                     ? Row(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     const SizedBox(
//                       width: 10,
//                       height: 10,
//                       child: CircularProgressIndicator(
//                         color: Colors.white,
//                         strokeWidth: 2,
//                       ),
//                     ),
//                     const SizedBox(width: 12),
//                     Text(
//                       'Connecting',
//                       style: TextStyle(
//                         fontSize: isTablet ? 18 : 16,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.white,
//                       ),
//                     ),
//                   ],
//                 )
//                     : Row(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   children: [
//                     const Icon(
//                       Icons.refresh,
//                       color: Colors.white,
//                       size: 24,
//                     ),
//                     const SizedBox(width: 8),
//                     Text(
//                       'Call Now',
//                       style: TextStyle(
//                         fontSize: isTablet ? 18 : 16,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.white,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildSupportCard(BuildContext context, double screenWidth, double screenHeight, bool isTablet) {
//     return Container(
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(12),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.05),
//             blurRadius: 8,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Padding(
//         padding: EdgeInsets.all(isTablet ? 20 : screenWidth * 0.04),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.center,
//           children: [
//             // Status text
//             Text(
//               'Need Help',
//               style: TextStyle(
//                 fontSize: isTablet ? 16 : screenWidth * 0.032,
//                 color: Colors.black87,
//                 fontWeight: FontWeight.w400,
//               ),
//               textAlign: TextAlign.center,
//             ),
//             SizedBox(height: isTablet ? 20 : screenHeight * 0.025),
//
//             // Icon container
//             Container(
//               width: isTablet ? 120 : screenWidth * 0.25,
//               height: isTablet ? 120 : screenWidth * 0.25,
//               decoration: BoxDecoration(
//                 color: const Color(0xFFE0E0E0),
//                 borderRadius: BorderRadius.circular(20),
//               ),
//               child: Center(
//                 child: Container(
//                   width: isTablet ? 60 : screenWidth * 0.12,
//                   height: isTablet ? 60 : screenWidth * 0.12,
//                   decoration: const BoxDecoration(
//                     color: Colors.grey,
//                     shape: BoxShape.circle,
//                   ),
//                   child: Icon(
//                     Icons.headset_mic_sharp,
//                     color: Colors.white,
//                     size: isTablet ? 32 : screenWidth * 0.07,
//                   ),
//                 ),
//               ),
//             ),
//
//             SizedBox(height: isTablet ? 20 : screenHeight * 0.025),
//
//             // Support info
//             Text(
//               'Contact Support',
//               style: TextStyle(
//                 fontSize: isTablet ? 18 : screenWidth * 0.035,
//                 fontWeight: FontWeight.w500,
//                 color: Colors.black,
//
//               ),textAlign: TextAlign.center,
//
//             ),
//
//             SizedBox(height: isTablet ? 24 : screenHeight * 0.03),
//
//             const Spacer(),
//
//             // Call Now button (Blue)
//             SizedBox(
//               width: double.infinity,
//               height: isTablet ? 50 : screenHeight * 0.055,
//
//               child: ElevatedButton(
//                 onPressed: () {
//                   // Handle support call action
//                 },
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: const Color(0xFF007AFF),
//                   foregroundColor: Colors.white,
//                   elevation: 4,
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                 ),
//                 child: Text(
//                   'Call Now',
//                   style: TextStyle(
//                     fontSize: isTablet ? 16 : screenWidth * 0.037,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//-------------------------------------above is old code working----------------------
