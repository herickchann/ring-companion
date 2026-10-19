package com.anotherbyte.ring_companion

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.util.Log

// Holds the app's process alive while the ring's Bluetooth link is wanted.
//
// The link lives in the Flutter engine, in this process, and Android stops a
// process soon after its last activity leaves the screen. A foreground
// service is the one thing that outranks that, at the price of a standing
// notification — which is why it runs only while a ring is wanted, and
// carries no logic of its own: the app decides when to start and stop it.
class RingLinkService : Service() {

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        createChannel()
        try {
            val notification = buildNotification()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE,
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (error: Exception) {
            // Refused — Bluetooth permission not granted yet, or the app is
            // no longer allowed to start one. Letting it escape would crash
            // the app over something it can simply retry from the foreground.
            Log.w(TAG, "Could not enter the foreground", error)
            stopSelf()
        }
        // Not sticky: a restarted service with no Flutter engine behind it
        // would show a notification promising a connection nothing holds.
        return START_NOT_STICKY
    }

    private fun createChannel() {
        val manager = getSystemService(NotificationManager::class.java)
        // Low importance: no sound, no heads-up. It is a status, not an alert.
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Ring connection",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Shown while the app keeps your ring connected."
            setShowBadge(false)
        }
        manager.createNotificationChannel(channel)
    }

    private fun buildNotification(): Notification {
        val launch = packageManager.getLaunchIntentForPackage(packageName)
        val open = launch?.let {
            PendingIntent.getActivity(
                this,
                0,
                it,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
        }
        return Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_ring)
            .setContentTitle("Ring Rhythm")
            .setContentText("Keeping your ring connected")
            .setCategory(Notification.CATEGORY_SERVICE)
            .setOngoing(true)
            .setShowWhen(false)
            .setContentIntent(open)
            .build()
    }

    private companion object {
        const val TAG = "RingLinkService"
        const val CHANNEL_ID = "ring_link"
        const val NOTIFICATION_ID = 4107
    }
}
