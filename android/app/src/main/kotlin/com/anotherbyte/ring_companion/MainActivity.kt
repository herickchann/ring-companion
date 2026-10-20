package com.anotherbyte.ring_companion

import android.content.Intent
import android.util.Log
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Health Connect drives its permission sheet through
// `registerForActivityResult`, which needs a ComponentActivity. FlutterActivity
// is not one; FlutterFragmentActivity is.
class MainActivity : FlutterFragmentActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> result.success(startRingLink())
                    "stop" -> {
                        stopService(Intent(this, RingLinkService::class.java))
                        result.success(null)
                    }
                    "update" -> {
                        RingLinkService.updateStatus(call.arguments as? Map<*, *>)
                        result.success(null)
                    }
                    "notificationSettings" -> {
                        try {
                            RingLinkService.createChannel(this)
                            startActivity(RingLinkService.notificationSettingsIntent(this))
                            result.success(true)
                        } catch (error: Exception) {
                            Log.w(TAG, "Could not open notification settings", error)
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // False when Android refuses, which it does for any start made while the
    // app is not on screen. Not an error to the caller: the next attempt from
    // the foreground is the one that counts.
    private fun startRingLink(): Boolean = try {
        ContextCompat.startForegroundService(
            this,
            Intent(this, RingLinkService::class.java),
        )
        true
    } catch (error: Exception) {
        Log.w(TAG, "Could not start the ring link service", error)
        false
    }

    private companion object {
        const val TAG = "MainActivity"
        const val CHANNEL = "com.anotherbyte.ring_companion/background_link"
    }
}
