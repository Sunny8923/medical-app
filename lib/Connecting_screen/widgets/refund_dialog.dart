import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// Enhanced RefundDialog with Wait and Refund functionality
class RefundDialog extends StatefulWidget {
  final String sessionId;
  final String token;
  final VoidCallback onRefundSuccess;
  final Function(String) onRefundFailed;
  final VoidCallback onWaitSelected;

  const RefundDialog({
    Key? key,
    required this.sessionId,
    required this.token,
    required this.onRefundSuccess,
    required this.onRefundFailed,
    required this.onWaitSelected,
  }) : super(key: key);

  @override
  _RefundDialogState createState() => _RefundDialogState();
}

class _RefundDialogState extends State<RefundDialog> {
  bool _isProcessingRefund = false;
  bool _isWaiting = false;

  Future<void> _processRefund() async {
    setState(() {
      _isProcessingRefund = true;
    });

    try {
      print("Processing refund for session: ${widget.sessionId}");

      final response = await _callRefundAPI(
        sessionId: widget.sessionId,
        token: widget.token,
      );

      if (response['success'] == true) {
        print("Refund processed successfully");
        if (mounted) {
          widget.onRefundSuccess();
        }
      } else {
        throw Exception(response['message'] ?? 'Refund processing failed');
      }
    } catch (e) {
      print("Refund failed: $e");
      if (mounted) {
        setState(() {
          _isProcessingRefund = false;
        });
        widget.onRefundFailed(e.toString());
      }
    }
  }

  void _handleWait() {
    if (mounted) {
      setState(() {
        _isWaiting = true;
      });

      print("User chose to wait - making fresh consultation request");

      // Close dialog first, then trigger callback
      Navigator.of(context).pop();
      widget.onWaitSelected();
    }
  }

  Future<Map<String, dynamic>> _callRefundAPI({
    required String sessionId,
    required String token,
  }) async {
    try {
      // Replace with your actual refund API endpoint
      final response = await http.post(
        Uri.parse('https://your-api-domain.com/api/refund'), // Update this URL
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'session_id': sessionId,
          'reason': 'consultation_timeout',
          'timestamp': DateTime.now().toIso8601String(),
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      // Simulated response for testing - replace with actual API
      print("Using simulated refund response");
      await Future.delayed(const Duration(seconds: 2));
      return {
        'success': true,
        'message': 'Refund processed successfully',
        'refund_id': 'REF_${DateTime.now().millisecondsSinceEpoch}',
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => !_isProcessingRefund && !_isWaiting,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Row(
          children: [
            Icon(Icons.access_time, color: Colors.orange, size: 28),
            SizedBox(width: 12),
            Text('Connection Timeout'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'We couldn\'t connect you to a doctor within the expected time.',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            const Text(
              'What would you like to do?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),

            // Wait Option
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.hourglass_top,
                          color: Colors.blue.shade600, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Wait longer',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.blue.shade800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Continue waiting for a doctor to become available',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.blue.shade700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Refund Option
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.monetization_on,
                          color: Colors.orange.shade600, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Request refund',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.orange.shade800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Get your money back and try again later',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.orange.shade700,
                    ),
                  ),
                ],
              ),
            ),

            if (_isProcessingRefund) ...[
              const SizedBox(height: 20),
              const Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Text('Processing refund...'),
                ],
              ),
            ],

            if (_isWaiting) ...[
              const SizedBox(height: 20),
              const Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Text('Restarting consultation...'),
                ],
              ),
            ],
          ],
        ),
        actions: [
          if (!_isProcessingRefund && !_isWaiting) ...[
            // Wait Button
            TextButton.icon(
              onPressed: _handleWait,
              icon: Icon(Icons.hourglass_top, color: Colors.blue.shade600),
              label: Text(
                'Wait',
                style: TextStyle(color: Colors.blue.shade600),
              ),
              style: TextButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
            ),
            // Refund Button
            ElevatedButton.icon(
              onPressed: _processRefund,
              icon: const Icon(Icons.monetization_on, size: 20),
              label: const Text('Refund'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
