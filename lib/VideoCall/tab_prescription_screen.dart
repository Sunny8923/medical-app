import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import '../APIServices/base_api.dart';
import 'models/doctor_info.dart';
import 'models/prescription_data.dart';
import 'services/thermal_printer_services.dart';
import 'widgets/doctor_info_card.dart';
import 'widgets/doctor_signature.dart';
import 'widgets/error_state_widget.dart';
import 'widgets/prescription_card.dart';

class TabPrescriptionScreen extends StatefulWidget {
  final String sessionId;
  final String token;

  const TabPrescriptionScreen({
    super.key,
    required this.sessionId,
    required this.token,
  });

  @override
  State<TabPrescriptionScreen> createState() => _TabPrescriptionScreenState();
}

class _TabPrescriptionScreenState extends State<TabPrescriptionScreen> {
  bool isLoading = true;
  List<PrescriptionData> prescriptions = [];
  DoctorInfo? doctorInfo;
  String errorMessage = '';
  bool _isPrinting = false;

  late ThermalPrinterService _printerService;
  final dateFormat = DateFormat('dd-MM-yyyy');
  final timeFormat = DateFormat('HH:mm');
  final currentDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _printerService = ThermalPrinterService();
    fetchPrescriptionData();
    _printerService.initializeConnection();
  }

  @override
  void dispose() {
    _printerService.dispose();
    super.dispose();
  }

  Future<void> fetchPrescriptionData() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      final Uri uri = Uri.parse('$baseapi/tab/get_drug_list_by_session')
          .replace(queryParameters: {'session_id': widget.sessionId});

      final response = await http.get(
        uri,
        headers: {'Authorization': 'Bearer ${widget.token}'},
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);

        // Parse doctor info
        String signaturePath = data['signature'] ?? '';
        String signatureUrl = '';
        if (signaturePath.isNotEmpty) {
          String fileName = signaturePath.startsWith(
                  'https://d116q8t0apa2jk.cloudfront.net/doctor_sign/')
              ? signaturePath.substring('doctor_sign/'.length)
              : signaturePath;
          signatureUrl =
              'https://d116q8t0apa2jk.cloudfront.net/doctor_sign/$fileName';
        }

        doctorInfo = DoctorInfo(
          name: data['doctor_name'] ?? 'Unknown Doctor',
          licenseNumber: data['license'] ?? '',
          qualification: '',
          speciality: '',
          signatureUrl: signatureUrl,
        );

        // Parse prescriptions
        prescriptions = (data['prescriptions'] as List<dynamic>? ?? [])
            .map((item) => PrescriptionData.fromJson(item))
            .toList();

        setState(() {
          isLoading = false;
        });

        print('Prescription data fetched successfully');
      } else {
        setState(() {
          errorMessage =
              'No prescriptions found (Error ${response.statusCode})';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Error fetching prescriptions: $e';
        isLoading = false;
      });
      print('Exception when fetching prescriptions: $e');
    }
  }

  Future<void> _handlePrint() async {
    if (_isPrinting || doctorInfo == null) return;

    setState(() {
      _isPrinting = true;
    });

    try {
      if (!_printerService.isConnected) {
        _showSnackBar("Connecting to printer...");
        final connected = await _printerService.initializeConnection();
        if (!connected) {
          _showSnackBar("Could not connect to printer");
          return;
        }
      }

      _showSnackBar("Printing...");
      final success = await _printerService.printPrescription(
        prescriptions: prescriptions,
        doctorInfo: doctorInfo!,
        token: widget.token,
      );

      if (success) {
        _showSnackBar("Printed successfully");
      } else {
        _showSnackBar("Printing failed");
      }
    } finally {
      setState(() {
        _isPrinting = false;
      });
    }
  }

  void _showSnackBar(String message, {Duration? duration}) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: duration ?? const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.only(bottom: 80, left: 20, right: 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'Prescriptions',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF243B6D),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: fetchPrescriptionData,
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: _buildPrintButton(),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorMessage.isNotEmpty) {
      return ErrorStateWidget(
        errorMessage: errorMessage,
        onRetry: fetchPrescriptionData,
      );
    }

    if (prescriptions.isEmpty) {
      return const Center(child: Text('No prescriptions found'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (doctorInfo != null) DoctorInfoCard(doctorInfo: doctorInfo!),
          const SizedBox(height: 16),
          const Text(
            'Medications',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF243B6D),
            ),
          ),
          const SizedBox(height: 8),
          ...prescriptions.map((prescription) => PrescriptionCard(
                prescription: prescription,
                dateFormat: dateFormat,
                timeFormat: timeFormat,
                currentDate: currentDate,
              )),
          if (doctorInfo != null)
            DoctorSignatureWidget(
              doctorInfo: doctorInfo!,
              token: widget.token,
            ),
        ],
      ),
    );
  }

  Widget _buildPrintButton() {
    return FloatingActionButton(
      onPressed: () {
        if (_isPrinting) {
          _showSnackBar("Print job already in progress");
          return;
        }

        if (!_printerService.isConnected) {
          _showPrinterConnectionDialog();
        } else {
          _handlePrint();
        }
      },
      backgroundColor: _isPrinting
          ? Colors.grey
          : _printerService.isConnected
              ? const Color(0xFF243B6D)
              : Colors.orange,
      child: _isPrinting
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : Icon(
              _printerService.isConnected ? Icons.print : Icons.print_disabled,
              color: Colors.white,
            ),
    );
  }

  void _showPrinterConnectionDialog() {
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Printer Not Connected"),
          content: const Text(
              "Printer is not connected. Would you like to connect now?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _printerService.initializeConnection().then((connected) {
                  if (connected) {
                    _handlePrint();
                  }
                });
              },
              child: const Text('Connect'),
            ),
          ],
        );
      },
    );
  }
}
