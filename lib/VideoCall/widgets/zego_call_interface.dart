import 'package:flutter/material.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';

import '../zego_call_manager.dart';
import '../zego_config.dart';

class ZegoCallInterface extends StatelessWidget {
  final String localUserId;
  final String callId;
  final VoidCallback onCallEnd;

  const ZegoCallInterface({
    super.key,
    required this.localUserId,
    required this.callId,
    required this.onCallEnd,
  });

  @override
  Widget build(BuildContext context) {
    return ZegoUIKitPrebuiltCall(
      appID: ZegoConfig.appID,
      appSign: ZegoConfig.appSign,
      userID: localUserId,
      userName: localUserId,
      callID: callId,
      config: ZegoCallManager.instance.createCallConfig(
        enableCamera: true,
        enableMicrophone: true,
        enableSpeaker: true,
      ),
      events: ZegoUIKitPrebuiltCallEvents(
        onCallEnd: (ZegoCallEndEvent event, VoidCallback defaultAction) async {
          print("📞 [ZEGO] Call ended: ${event.reason}");
          onCallEnd();
        },
      ),
    );
  }
}
