import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

mixin ConnectivityMixin<T extends StatefulWidget> on State<T> {
  late StreamSubscription<List<ConnectivityResult>> connectivitySubscription;
  bool isConnected = true;
  DateTime? disconnectionTime;
  bool hasNavigatedDueToDisconnection = false;

  void initializeConnectivity({
    required VoidCallback onConnectionLost,
    required VoidCallback onConnectionRestored,
  }) {
    connectivitySubscription = Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      if (!mounted) return;

      final bool hasConnection = !results.contains(ConnectivityResult.none);

      if (mounted) {
        setState(() {
          isConnected = hasConnection;
        });

        if (!hasConnection) {
          disconnectionTime = DateTime.now();
          onConnectionLost();
        } else {
          if (disconnectionTime != null) {
            onConnectionRestored();
          }
        }
      }
    });
  }

  void disposeConnectivity() {
    connectivitySubscription.cancel();
  }

  void showConnectionStatus(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isConnected ? Colors.green : Colors.orange,
          margin: const EdgeInsets.only(bottom: 200, left: 20, right: 20),
        ),
      );
    }
  }
}
