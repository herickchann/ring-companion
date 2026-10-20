package com.anotherbyte.ring_companion

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.Context
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.util.Log

// Holds the app's process alive while the ring's Bluetooth link is wanted.
//
// The link lives in the Flutter engine, in this process, and Android stops a
// process soon after its last activity leaves the screen. A foreground
// service is the one thing that outranks that, at the price of a standing
// notification — which is why it runs only while a ring is wanted, and
// carries no logic of its own: the app decides when to start and stop it.
class RingLinkService : Service() {

    private var foregroundReady = false

    override fun onCreate() {
        super.onCreate()
        active = this
    }

    override fun onDestroy() {
        foregroundReady = false
        if (active === this) active = null
        super.onDestroy()
    }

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
            foregroundReady = true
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

    private fun createChannel() = createChannel(this)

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
        val visibility = PendingIntent.getActivity(
            this,
            1,
            notificationSettingsIntent(this),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val builder = Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_ring)
            .setContentTitle(status.title)
            .setContentText(status.text)
            .setStyle(Notification.BigTextStyle().bigText(status.text))
            .setSubText("RingBuddy")
            .setCategory(Notification.CATEGORY_SERVICE)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(status.readAt != null)
            .setContentIntent(open)
            .addAction(Notification.Action.Builder(null, "Show / hide", visibility).build())
        status.readAt?.let { builder.setWhen(it) }
        return builder.build()
    }

    companion object {
        const val TAG = "RingLinkService"
        const val CHANNEL_ID = "ring_link"
        const val NOTIFICATION_ID = 4107

        private data class Status(
            val title: String = "Connecting to ring",
            val text: String = "Battery not available yet",
            val readAt: Long? = null,
        )

        private var status = Status()
        private var active: RingLinkService? = null

        fun updateStatus(arguments: Map<*, *>?) {
            val args = arguments ?: return
            val next = Status(
                title = args["title"] as? String ?: return,
                text = args["text"] as? String ?: return,
                readAt = (args["readAt"] as? Number)?.toLong(),
            )
            if (status == next) return
            status = next
            val service = active ?: return
            if (!service.foregroundReady) return
            service.getSystemService(NotificationManager::class.java)
                .notify(NOTIFICATION_ID, service.buildNotification())
        }

        fun createChannel(context: Context) {
            val channel = NotificationChannel(
                CHANNEL_ID, "Ring connection", NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Ring battery and Bluetooth connection status."
                setShowBadge(false)
                setSound(null, null)
                enableVibration(false)
            }
            context.getSystemService(NotificationManager::class.java)
                .createNotificationChannel(channel)
        }

        fun notificationSettingsIntent(context: Context): Intent =
            Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                .putExtra(Settings.EXTRA_CHANNEL_ID, CHANNEL_ID)
    }
}
