import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:intl/intl.dart';
import 'package:usb_serial/usb_serial.dart';

import '../models/doctor_info.dart';
import '../models/prescription_data.dart';

class ThermalPrinterService {
  UsbPort? _printerPort;
  UsbDevice? _printerDevice;
  bool _isPrinterConnected = false;
  bool _isPrinterInitializing = false;
  String _printerStatus = "Not initialized";

  bool get isConnected => _isPrinterConnected;
  bool get isInitializing => _isPrinterInitializing;
  String get status => _printerStatus;

  Future<bool> initializeConnection() async {
    if (_isPrinterInitializing) {
      print("Printer initialization already in progress");
      return false;
    }

    _isPrinterInitializing = true;
    _printerStatus = "Connecting...";
    print("Starting printer connection");

    try {
      if (_printerPort != null) {
        try {
          await _printerPort!.close();
          print("Closed existing connection");
        } catch (e) {
          print("Error closing port: $e");
        }
        _printerPort = null;
      }

      List<UsbDevice> devices = await UsbSerial.listDevices();
      if (devices.isEmpty) {
        print("No USB devices found");
        _isPrinterConnected = false;
        _printerStatus = "No USB devices";
        return false;
      }

      print("Found ${devices.length} USB devices:");
      for (var device in devices) {
        print("VID:${device.vid}, PID:${device.pid}");
      }

      _printerDevice = null;
      for (var device in devices) {
        if (device.vid == 4070 && device.pid == 33054) {
          _printerDevice = device;
          print("Found printer device matching exact VID/PID");
          break;
        }
      }

      if (_printerDevice == null && devices.isNotEmpty) {
        _printerDevice = devices.first;
        print(
            "Using first available device: VID:${devices.first.vid}, PID:${devices.first.pid}");
      }

      if (_printerDevice == null) {
        print("No devices available");
        _isPrinterConnected = false;
        _printerStatus = "No printer found";
        return false;
      }

      // Try direct USB printing approach
      try {
        const platform = MethodChannel('com.bharatteleclinic/usb_printer');
        final bool success = await platform.invokeMethod('printTest', {
          'vendorId': _printerDevice!.vid,
          'productId': _printerDevice!.pid,
        });

        if (success) {
          _isPrinterConnected = true;
          _printerStatus = "Connected (Direct USB)";
          print("Printer connected using direct USB");
          return true;
        }
      } catch (e) {
        print("Direct USB approach failed: $e");
      }

      // Fallback to UsbSerial approach
      try {
        _printerPort = await _printerDevice!.create();
        if (_printerPort == null) {
          _isPrinterConnected = false;
          _printerStatus = "Port creation failed";
          return false;
        }

        bool opened = await _printerPort!.open();
        if (!opened) {
          _isPrinterConnected = false;
          _printerStatus = "Port open failed";
          return false;
        }

        await _printerPort!.setDTR(true);
        await _printerPort!.setRTS(true);
        await _printerPort!.setPortParameters(
            9600, UsbPort.DATABITS_8, UsbPort.STOPBITS_1, UsbPort.PARITY_NONE);

        _isPrinterConnected = true;
        _printerStatus = "Connected (Serial)";
        print("Printer connected via serial");
        return true;
      } catch (e) {
        print("UsbSerial approach failed: $e");
        _isPrinterConnected = false;
        _printerStatus = "Serial failed";
        return false;
      }
    } catch (e) {
      print("Initialization error: $e");
      _isPrinterConnected = false;
      _printerStatus = "Init failed";
      return false;
    } finally {
      _isPrinterInitializing = false;
      print("Initialization completed. Connected: $_isPrinterConnected");
    }
  }

  Future<bool> printPrescription({
    required List<PrescriptionData> prescriptions,
    required DoctorInfo doctorInfo,
    required String token,
  }) async {
    try {
      final profile = await CapabilityProfile.load();
      final generator = Generator(PaperSize.mm58, profile);
      List<int> bytes = [];

      // Build print data
      bytes.addAll(generator.reset());
      bytes
          .addAll(generator.setStyles(const PosStyles(align: PosAlign.center)));

      // Header
      bytes.addAll(generator.text('BharatTeleClinic',
          styles: const PosStyles(
              bold: true,
              height: PosTextSize.size2,
              width: PosTextSize.size2)));
      bytes.addAll(generator.text('BharatTelePharma Pvt.Ltd.'));
      bytes.addAll(generator.hr());

      // Doctor details
      bytes.addAll(generator.text('Doctor: ${doctorInfo.name.trim()}'));
      if (doctorInfo.licenseNumber.isNotEmpty) {
        bytes.addAll(
            generator.text('License: ${doctorInfo.licenseNumber.trim()}'));
      }

      // Date and time
      final currentDate = DateTime.now();
      final dateFormat = DateFormat('dd-MM-yyyy');
      final timeFormat = DateFormat('HH:mm');
      bytes.addAll(generator.text('Date: ${dateFormat.format(currentDate)}'));
      bytes.addAll(generator.text('Time: ${timeFormat.format(currentDate)}'));
      bytes.addAll(generator.hr());

      // Medications
      bytes.addAll(generator.setStyles(const PosStyles(align: PosAlign.left)));
      bytes.addAll(
          generator.text('MEDICATIONS', styles: const PosStyles(bold: true)));

      for (var prescription in prescriptions) {
        bytes.addAll(generator.text(prescription.drugName,
            styles: const PosStyles(bold: true)));
        bytes.addAll(generator
            .text('Dosage: ${prescription.dosage} ${prescription.unit}'));
        bytes.addAll(generator.text('Freq: ${prescription.frequencyPattern}'));
        bytes.addAll(generator.text('Duration: ${prescription.duration} days'));

        if (prescription.instruction != null &&
            prescription.instruction!.isNotEmpty) {
          _addWrappedText(
              bytes, generator, 'Instruction:', prescription.instruction!,
              maxCharsPerLine: 24);
        }
        if (prescription.notes != null && prescription.notes!.isNotEmpty) {
          _addWrappedText(bytes, generator, 'Notes:', prescription.notes!,
              maxCharsPerLine: 24);
        }
        bytes.addAll(generator.hr());
      }

      // Signature section
      bytes.addAll(generator.setStyles(const PosStyles(align: PosAlign.right)));
      bytes.addAll(generator.text('Signature'));

      // Try to print signature image
      if (doctorInfo.signatureUrl.isNotEmpty) {
        try {
          final response = await http.get(Uri.parse(doctorInfo.signatureUrl));
          if (response.statusCode == 200) {
            final img.Image? originalImage =
                img.decodeImage(response.bodyBytes);
            if (originalImage != null) {
              final img.Image resizedImage =
                  img.copyResize(originalImage, width: 200);
              bytes.addAll(generator.text('Doctor Signature:'));
              bytes.addAll(generator.feed(1));
              bytes.addAll(
                  generator.imageRaster(resizedImage, align: PosAlign.right));
              bytes.addAll(generator.feed(1));
            }
          }
        } catch (e) {
          print("Error processing signature image: $e");
          bytes.addAll(generator.feed(2));
        }
      } else {
        bytes.addAll(generator.feed(2));
      }

      bytes.addAll(generator.text('Dr. ${doctorInfo.name.trim()}'));

      // Footer
      bytes
          .addAll(generator.setStyles(const PosStyles(align: PosAlign.center)));
      bytes.addAll(generator.feed(1));

      String disclaimer =
          "This prescription is issued based on a teleconsultation. Consult your doctor in case of adverse reactions.";
      _addWrappedText(bytes, generator, '', disclaimer, maxCharsPerLine: 24);

      bytes.addAll(generator.feed(1));
      bytes.addAll(generator.text('THANK YOU! VISIT AGAIN!',
          styles: const PosStyles(bold: true)));
      bytes.addAll(generator.text('admin@bharatteleclinic.co'));
      bytes.addAll(generator.text('+919581870076'));
      bytes.addAll(generator.feed(3));
      bytes.addAll(generator.cut());

      // Send to printer
      return await _sendToPrinter(bytes);
    } catch (e) {
      print("Print job failed: $e");
      return false;
    }
  }

  Future<bool> _sendToPrinter(List<int> bytes) async {
    try {
      const platform = MethodChannel('com.bharatteleclinic/usb_printer');
      final bool success = await platform.invokeMethod('printData', {
        'vendorId': _printerDevice!.vid,
        'productId': _printerDevice!.pid,
        'data': Uint8List.fromList(bytes),
      });

      if (success) {
        print("Print successful via direct USB");
        return true;
      } else {
        throw Exception("Direct USB printing failed");
      }
    } catch (e) {
      print("Direct USB printing failed: $e");

      // Fallback to serial port
      if (_printerPort != null && _printerStatus.contains("Serial")) {
        try {
          const int chunkSize = 256;
          final Uint8List data = Uint8List.fromList(bytes);

          for (int i = 0; i < data.length; i += chunkSize) {
            int end =
                (i + chunkSize < data.length) ? i + chunkSize : data.length;
            Uint8List chunk = data.sublist(i, end);
            await _printerPort!.write(chunk);
            await Future.delayed(const Duration(milliseconds: 200));
          }

          print("Print successful via serial port");
          return true;
        } catch (serialError) {
          print("Serial printing failed: $serialError");
          return false;
        }
      }
      return false;
    }
  }

  void _addWrappedText(
      List<int> bytes, Generator generator, String label, String text,
      {int maxCharsPerLine = 24}) {
    if (label.isNotEmpty) {
      bytes.addAll(generator.text(label));
    }

    for (int i = 0; i < text.length; i += maxCharsPerLine) {
      int end = (i + maxCharsPerLine < text.length)
          ? i + maxCharsPerLine
          : text.length;

      if (end < text.length && text[end] != ' ') {
        int lastSpace = text.substring(i, end).lastIndexOf(' ');
        if (lastSpace > 0) {
          end = i + lastSpace + 1;
        }
      }

      bytes.addAll(generator.text('  ${text.substring(i, end).trim()}'));
    }
  }

  void dispose() {
    if (_printerPort != null) {
      try {
        _printerPort!.close();
      } catch (e) {
        print("Error closing printer port: $e");
      }
      _printerPort = null;
    }
  }
}
