package com.example.tablet_degim

import android.content.Context
import android.media.AudioManager
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {

    private val CHANNEL = "app.audio"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "setSpeakerOn") {
                    val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager

                    // ✅ Set audio mode to media (important)
                    audioManager.mode = AudioManager.MODE_NORMAL

                    // ✅ Force speaker on
                    audioManager.isSpeakerphoneOn = true

                    // Optional: ensure volume is max
                    val maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                    audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, maxVolume, 0)

                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}