package com.example.stingy

import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val METHOD_CHANNEL = "com.example.stingy/background_voice"
        private const val EVENT_CHANNEL = "com.example.stingy/background_voice_events"
        private const val PREFS_NAME = "stingy_bg_prefs"
        private const val KEY_PENDING = "pending_transcripts"

        @Volatile
        private var eventSink: EventChannel.EventSink? = null
        private val mainHandler = Handler(Looper.getMainLooper())

        fun deliverBackgroundTranscript(context: Context, transcript: String): Boolean {
            val sink = eventSink
            return if (sink != null) {
                mainHandler.post { sink.success(transcript) }
                true
            } else {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val existing = prefs.getStringSet(KEY_PENDING, emptySet())?.toMutableSet() ?: mutableSetOf()
                existing.add(transcript)
                prefs.edit().putStringSet(KEY_PENDING, existing).apply()
                false
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startService" -> {
                        val intent = Intent(this, VoiceForegroundService::class.java).apply {
                            action = VoiceForegroundService.ACTION_START_SERVICE
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(true)
                    }
                    "stopService" -> {
                        val intent = Intent(this, VoiceForegroundService::class.java).apply {
                            action = VoiceForegroundService.ACTION_STOP_SERVICE
                        }
                        startService(intent)
                        result.success(true)
                    }
                    "isServiceRunning" -> {
                        result.success(VoiceForegroundService.isRunning)
                    }
                    "consumePendingTranscripts" -> {
                        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                        val pending = prefs.getStringSet(KEY_PENDING, emptySet())?.toList() ?: emptyList()
                        prefs.edit().remove(KEY_PENDING).apply()
                        result.success(pending)
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })
    }
}