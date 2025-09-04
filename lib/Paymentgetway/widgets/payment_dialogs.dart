// import 'dart:async';
// import 'package:flutter/material.dart';
//
// class PaymentDialogs {
//   bool isTablet = false;
//   static void showQRCodeDialog({
//     required BuildContext context,
//     required String qrCodeUrl,
//     required Stream<int> timerStream,
//     required VoidCallback onClose,
//   }) {
//     bool dialogActive = true;
//     StreamSubscription<int>? timerSubscription;
//
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (BuildContext dialogContext) {
//         return StatefulBuilder(
//           builder: (BuildContext context, StateSetter setDialogState) {
//             // Listen to timer updates
//             timerSubscription = timerStream.listen((remainingSeconds) {
//               if (dialogActive) {
//                 setDialogState(() {
//                   // Trigger rebuild to show updated time
//                 });
//
//                 if (remainingSeconds <= 0) {
//                   _closeDialog(dialogContext);
//                   dialogActive = false;
//                 }
//               }
//             });
//
//             return PopScope(
//               onPopInvoked: (didPop) {
//                 dialogActive = false;
//                 timerSubscription?.cancel();
//                 onClose();
//               },
//               child: Dialog(
//                 backgroundColor: Colors.white,
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//                 insetPadding: EdgeInsets.zero,
//                 child: Container(
//                   width: MediaQuery.of(context).size.width - 40,
//                   height: MediaQuery.of(context).size.height - 100,
//                   // margin: EdgeInsets.only(left: 20, right: 20),
//                   child: Column(
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       Image.network(
//                         qrCodeUrl,
//                         width: MediaQuery.of(context).size.width,
//                         height: 620,
//                         fit: BoxFit.contain,
//                         errorBuilder: (context, error, stackTrace) {
//                           return Container(
//                             width: 450,
//                             height: 500,
//                             color: Colors.grey[200],
//                             child: const Center(
//                               child: Text('Failed to load QR code'),
//                             ),
//                           );
//                         },
//                       ),
//                       StreamBuilder<int>(
//                         stream: timerStream,
//                         builder: (context, snapshot) {
//                           if (!snapshot.hasData) return const SizedBox.shrink();
//
//                           int remainingSeconds = snapshot.data!;
//                           return Padding(
//                             padding: const EdgeInsets.all(15),
//                             child: Text(
//                               'Payment expires in ${_formatTime(remainingSeconds)}',
//                               style: TextStyle(
//                                 fontSize: 12,
//                                 fontWeight: FontWeight.bold,
//                                 color: remainingSeconds < 60
//                                     ? Colors.red
//                                     : Colors.green.shade800,
//                               ),
//                             ),
//                           );
//                         },
//                       ),
//                       TextButton(
//                         onPressed: () {
//                           dialogActive = false;
//                           timerSubscription?.cancel();
//                           _closeDialog(dialogContext);
//                           onClose();
//                         },
//                         child: const Icon(
//                           Icons.close,
//                           color: Colors.red,
//                           size: 18,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             );
//           },
//         );
//       },
//     ).then((_) {
//       dialogActive = false;
//       timerSubscription?.cancel();
//     });
//   }
//
//   static void showExpirationDialog({
//     required BuildContext context,
//     required VoidCallback onTryAgain,
//     required VoidCallback onCancel,
//   }) {
//     int dialogCountdown = 15;
//     bool dialogActive = true;
//     Timer? countdownTimer;
//
//     final countdownController = StreamController<int>.broadcast();
//     countdownController.add(dialogCountdown);
//
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (BuildContext dialogContext) {
//         // Start countdown after dialog is built
//         WidgetsBinding.instance.addPostFrameCallback((_) {
//           countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
//             if (!dialogActive) {
//               timer.cancel();
//               return;
//             }
//
//             dialogCountdown--;
//
//             if (!countdownController.isClosed) {
//               countdownController.add(dialogCountdown);
//             }
//
//             if (dialogCountdown <= 0) {
//               timer.cancel();
//               dialogActive = false;
//
//               if (!countdownController.isClosed) {
//                 countdownController.close();
//               }
//
//               _closeDialog(dialogContext);
//               onCancel();
//             }
//           });
//         });
//
//         return StreamBuilder<int>(
//           stream: countdownController.stream,
//           initialData: dialogCountdown,
//           builder: (context, snapshot) {
//             return AlertDialog(
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(15),
//               ),
//               title: Row(
//                 children: [
//                   Icon(Icons.timer_off, color: Colors.red[700], size: 28),
//                   const SizedBox(width: 10),
//                   const Text(
//                     "Payment Expired",
//                     style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
//                   ),
//                 ],
//               ),
//               content: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 crossAxisAlignment: CrossAxisAlignment.center,
//                 children: [
//                   const Text(
//                     "Your payment session has timed out due to inactivity.\nWould you like to try again?",
//                     style: TextStyle(fontSize: 12),
//                     textAlign: TextAlign.center,
//                   ),
//                   const SizedBox(height: 15),
//                   Container(
//                     padding:
//                         const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
//                     decoration: BoxDecoration(
//                       color: Colors.grey[200],
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         const Icon(Icons.access_time,
//                             size: 18, color: Colors.red),
//                         const SizedBox(width: 5),
//                         Text(
//                           "Auto-redirecting in ${snapshot.data} sec",
//                           style: const TextStyle(color: Colors.red),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//               actions: [
//                 TextButton(
//                   onPressed: () {
//                     dialogActive = false;
//                     countdownTimer?.cancel();
//                     if (!countdownController.isClosed) {
//                       countdownController.close();
//                     }
//                     _closeDialog(dialogContext);
//                     onCancel();
//                   },
//                   child: const Text(
//                     "Cancel",
//                     style: TextStyle(color: Colors.grey, fontSize: 16),
//                   ),
//                 ),
//                 ElevatedButton(
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.red,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     padding: const EdgeInsets.symmetric(
//                         horizontal: 16, vertical: 10),
//                   ),
//                   onPressed: () {
//                     dialogActive = false;
//                     countdownTimer?.cancel();
//                     if (!countdownController.isClosed) {
//                       countdownController.close();
//                     }
//                     _closeDialog(dialogContext);
//                     onTryAgain();
//                   },
//                   child: const Text(
//                     "Try Again",
//                     style: TextStyle(color: Colors.white, fontSize: 16),
//                   ),
//                 ),
//               ],
//               actionsPadding:
//                   const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//             );
//           },
//         );
//       },
//     ).then((_) {
//       dialogActive = false;
//       countdownTimer?.cancel();
//       if (!countdownController.isClosed) {
//         countdownController.close();
//       }
//     });
//   }
//
//   static void showPendingPaymentDialog({
//     required BuildContext context,
//     required VoidCallback onGoBack,
//   }) {
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (BuildContext context) {
//         return AlertDialog(
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(15),
//           ),
//           title: Row(
//             children: [
//               Icon(Icons.pending_actions, color: Colors.orange[700], size: 28),
//               const SizedBox(width: 10),
//               const Text(
//                 "Payment Pending",
//                 style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
//               ),
//             ],
//           ),
//           content: const Column(
//             mainAxisSize: MainAxisSize.min,
//             crossAxisAlignment: CrossAxisAlignment.center,
//             children: [
//               Text(
//                 "Your payment is being processed. Please wait for confirmation.\n\nIf your payment is deducted, it will be refunded if the consultation cannot be started.",
//                 style: TextStyle(fontSize: 14),
//                 textAlign: TextAlign.center,
//               ),
//               SizedBox(height: 20),
//               CircularProgressIndicator(
//                 valueColor: AlwaysStoppedAnimation<Color>(Colors.orange),
//               ),
//             ],
//           ),
//           actions: [
//             TextButton(
//               onPressed: onGoBack,
//               child: const Text(
//                 "Go Back",
//                 style: TextStyle(color: Colors.grey, fontSize: 16),
//               ),
//             ),
//           ],
//           actionsPadding:
//               const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//         );
//       },
//     );
//   }
//
//   static String _formatTime(int seconds) {
//     int minutes = seconds ~/ 60;
//     int remainingSeconds = seconds % 60;
//     return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
//   }
//
//   static void _closeDialog(BuildContext context) {
//     try {
//       if (Navigator.of(context).canPop()) {
//         Navigator.of(context).pop();
//       }
//     } catch (e) {
//       print("Error closing dialog: $e");
//     }
//   }
// }
import 'dart:async';
import 'package:flutter/material.dart';

class PaymentDialogs {
  bool isTablet = false;
  static void showQRCodeDialog({
    required BuildContext context,
    required String qrCodeUrl,
    required Stream<int> timerStream,
    required VoidCallback onClose,
  }) {
    bool dialogActive = true;
    StreamSubscription<int>? timerSubscription;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            // Listen to timer updates
            timerSubscription = timerStream.listen((remainingSeconds) {
              if (dialogActive) {
                setDialogState(() {
                  // Trigger rebuild to show updated time
                });

                if (remainingSeconds <= 0) {
                  _closeDialog(dialogContext);
                  dialogActive = false;
                }
              }
            });

            return PopScope(
              onPopInvoked: (didPop) {
                dialogActive = false;
                timerSubscription?.cancel();
                onClose();
              },
              child: Dialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                insetPadding: EdgeInsets.zero,
                child: Container(
                  width: MediaQuery.of(context).size.width - 40,
                  height: MediaQuery.of(context).size.height - 100,
                  // margin: EdgeInsets.only(left: 20, right: 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.network(
                        qrCodeUrl,
                        width: MediaQuery.of(context).size.width,
                        height: 620,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 450,
                            height: 500,
                            color: Colors.grey[200],
                            child: const Center(
                              child: Text('Failed to load QR code'),
                            ),
                          );
                        },
                      ),
                      StreamBuilder<int>(
                        stream: timerStream,
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) return const SizedBox.shrink();

                          int remainingSeconds = snapshot.data!;
                          return Padding(
                            padding: const EdgeInsets.all(15),
                            child: Text(
                              'Payment expires in ${_formatTime(remainingSeconds)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: remainingSeconds < 60
                                    ? Colors.red
                                    : Colors.green.shade800,
                              ),
                            ),
                          );
                        },
                      ),
                      TextButton(
                        onPressed: () {
                          dialogActive = false;
                          timerSubscription?.cancel();
                          _closeDialog(dialogContext);
                          onClose();
                        },
                        child: const Icon(
                          Icons.close,
                          color: Colors.red,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).then((_) {
      dialogActive = false;
      timerSubscription?.cancel();
    });
  }

  static void showExpirationDialog({
    required BuildContext context,
    required VoidCallback onTryAgain,
    required VoidCallback onCancel,
  }) {
    int dialogCountdown = 15;
    bool dialogActive = true;
    Timer? countdownTimer;

    final countdownController = StreamController<int>.broadcast();
    countdownController.add(dialogCountdown);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        // Start countdown after dialog is built
        WidgetsBinding.instance.addPostFrameCallback((_) {
          countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
            if (!dialogActive) {
              timer.cancel();
              return;
            }

            dialogCountdown--;

            if (!countdownController.isClosed) {
              countdownController.add(dialogCountdown);
            }

            if (dialogCountdown <= 0) {
              timer.cancel();
              dialogActive = false;

              if (!countdownController.isClosed) {
                countdownController.close();
              }

              _closeDialog(dialogContext);
              onCancel();
            }
          });
        });

        return StreamBuilder<int>(
          stream: countdownController.stream,
          initialData: dialogCountdown,
          builder: (context, snapshot) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              title: Row(
                children: [
                  Icon(Icons.timer_off, color: Colors.red[700], size: 28),
                  const SizedBox(width: 10),
                  const Text(
                    "Payment Expired",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Text(
                    "Your payment session has timed out due to inactivity.\nWould you like to try again?",
                    style: TextStyle(fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 15),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.access_time,
                            size: 18, color: Colors.red),
                        const SizedBox(width: 5),
                        Text(
                          "Auto-redirecting in ${snapshot.data} sec",
                          style: const TextStyle(color: Colors.red),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    dialogActive = false;
                    countdownTimer?.cancel();
                    if (!countdownController.isClosed) {
                      countdownController.close();
                    }
                    _closeDialog(dialogContext);
                    onCancel();
                  },
                  child: const Text(
                    "Cancel",
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                  ),
                  onPressed: () {
                    dialogActive = false;
                    countdownTimer?.cancel();
                    if (!countdownController.isClosed) {
                      countdownController.close();
                    }
                    _closeDialog(dialogContext);
                    onTryAgain();
                  },
                  child: const Text(
                    "Try Again",
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
              ],
              actionsPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            );
          },
        );
      },
    ).then((_) {
      dialogActive = false;
      countdownTimer?.cancel();
      if (!countdownController.isClosed) {
        countdownController.close();
      }
    });
  }

  static void showPendingPaymentDialog({
    required BuildContext context,
    required VoidCallback onGoBack,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Row(
            children: [
              Icon(Icons.pending_actions, color: Colors.orange[700], size: 28),
              const SizedBox(width: 10),
              const Text(
                "Payment Pending",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
              ),
            ],
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                "Your payment is being processed. Please wait for confirmation.\n\nIf your payment is deducted, it will be refunded if the consultation cannot be started.",
                style: TextStyle(fontSize: 14),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 20),
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.orange),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: onGoBack,
              child: const Text(
                "Go Back",
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            ),
          ],
          actionsPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        );
      },
    );
  }

  static String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  static void _closeDialog(BuildContext context) {
    try {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      print("Error closing dialog: $e");
    }
  }
}