package com.thanhbk.presence_location

import android.Manifest
import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.location.Location
import android.location.LocationManager
import android.os.BatteryManager
import android.os.Build
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import androidx.core.location.LocationManagerCompat
import com.google.android.gms.location.FusedLocationProviderClient
import com.google.android.gms.location.LocationAvailability
import com.google.android.gms.location.LocationCallback
import com.google.android.gms.location.LocationRequest
import com.google.android.gms.location.LocationResult
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority

private const val TAG = "PresenceLocation"

/** What Dart asked for: the cadence and the text of the ongoing notification. */
internal data class PresenceConfig(
    val intervalMs: Long,
    val minDistanceM: Float,
    val priority: Int,
    val title: String,
    val body: String,
    val stopLabel: String,
    val channelName: String,
)

internal fun priorityOf(name: String?): Int? = when (name) {
    "low" -> Priority.PRIORITY_LOW_POWER
    "balanced" -> Priority.PRIORITY_BALANCED_POWER_ACCURACY
    "high" -> Priority.PRIORITY_HIGH_ACCURACY
    else -> null
}

/**
 * Takes positions while the screen is off, from the photographer switching "Sẵn sàng" on until it
 * goes off. Everything runs on the main thread, in the app's process.
 *
 * It is started with a plain `startService` while the app is open: Android allows no location
 * service to start from the background, and this way a refused `startForeground` ends quietly
 * instead of crashing the app.
 */
class PresenceLocationService : Service() {
    private lateinit var fused: FusedLocationProviderClient

    /** The config already in effect; null before the service is in the foreground. */
    private var applied: PresenceConfig? = null
    private var ended = false

    /** One instance for the service's life: a new request replaces the one it had. */
    private val callback = object : LocationCallback() {
        override fun onLocationResult(result: LocationResult) {
            val location = result.lastLocation ?: return
            if (!ended) onFix(location)
        }

        override fun onLocationAvailability(availability: LocationAvailability) {
            // Also false for a moment indoors: only a real loss ends the service.
            if (!ended && !availability.isLocationAvailable && !canLocate()) fail("permission")
        }
    }

    override fun onCreate() {
        super.onCreate()
        fused = LocationServices.getFusedLocationProviderClient(this)
        running = this
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val config = wanted
        when {
            // Stopped before it came up, or a tap on a notification left behind.
            config == null -> end()
            intent?.action == ACTION_STOP -> {
                // Dart now tells the server; the CPU stays up for it.
                FixWakeLock.acquire(this)
                fail("stoppedByUser", keepAwake = true)
            }
            else -> apply(config)
        }
        return START_NOT_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onTaskRemoved(rootIntent: Intent?) {
        fail("stoppedBySystem")
    }

    override fun onDestroy() {
        // Not by end(): the system took it.
        if (!ended) fail("stoppedBySystem")
        super.onDestroy()
    }

    private fun apply(config: PresenceConfig) {
        val before = applied
        if (ended || config == before) return
        if (!canLocate()) {
            fail("permission")
            return
        }
        try {
            if (before == null) {
                ServiceCompat.startForeground(
                    this,
                    PresenceNotifications.ONGOING_ID,
                    PresenceNotifications.ongoing(this, config),
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
                    } else {
                        0
                    },
                )
            } else if (!config.sameNotice(before)) {
                // Not startForeground again: with the screen off Android could refuse it.
                PresenceNotifications.update(this, config)
            }
            if (before == null || !config.sameRequest(before)) request(config)
            applied = config
        } catch (e: SecurityException) {
            Log.w(TAG, "location refused: ${e.javaClass.simpleName}")
            fail("permission")
        } catch (e: IllegalStateException) {
            // ForegroundServiceStartNotAllowedException (Android 12+).
            Log.w(TAG, "foreground refused: ${e.javaClass.simpleName}")
            fail("stoppedBySystem")
        }
    }

    /** Throws [SecurityException] without the permission; [apply] handles it. */
    @SuppressLint("MissingPermission")
    private fun request(config: PresenceConfig) {
        val request = LocationRequest.Builder(config.priority, config.intervalMs)
            // Other apps' positions must not come faster than the server takes ours.
            .setMinUpdateIntervalMillis(config.intervalMs)
            .setMinUpdateDistanceMeters(config.minDistanceM)
            .build()
        fused.requestLocationUpdates(request, callback, Looper.getMainLooper())
            .addOnFailureListener { e ->
                Log.w(TAG, "location request failed: ${e.javaClass.simpleName}")
                if (!ended) fail(if (canLocate()) "stoppedBySystem" else "permission")
            }
    }

    private fun onFix(location: Location) {
        val (percent, charging) = battery()
        // Before the event: the CPU stays up until Dart says done, 10 s at most.
        FixWakeLock.acquire(this)
        val sent = owner?.emit(
            mapOf(
                "type" to "fix",
                "lat" to location.latitude,
                "lng" to location.longitude,
                "accuracyM" to location.accuracy.toDouble(),
                "atMs" to location.time,
                "batteryPct" to percent,
                "charging" to charging,
            ),
        ) ?: false
        if (!sent) FixWakeLock.done()
    }

    /** Percent and plugged in; null when the device does not say. */
    private fun battery(): Pair<Int?, Boolean?> {
        // A sticky broadcast: read once, nothing stays registered.
        val status = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
            ?: return null to null
        val level = status.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
        val scale = status.getIntExtra(BatteryManager.EXTRA_SCALE, -1)
        val plugged = status.getIntExtra(BatteryManager.EXTRA_PLUGGED, -1)
        return (if (level >= 0 && scale > 0) level * 100 / scale else null) to
            (if (plugged >= 0) plugged != 0 else null)
    }

    /** The permission is there and the device's location is on. */
    private fun canLocate(): Boolean {
        val granted = listOf(
            Manifest.permission.ACCESS_FINE_LOCATION,
            Manifest.permission.ACCESS_COARSE_LOCATION,
        ).any {
            ContextCompat.checkSelfPermission(this, it) == PackageManager.PERMISSION_GRANTED
        }
        val manager = getSystemService(LocationManager::class.java)
        return granted && manager != null && LocationManagerCompat.isLocationEnabled(manager)
    }

    /** Ends by itself and tells Dart why. */
    private fun fail(reason: String, keepAwake: Boolean = false) {
        if (ended) return
        val to = owner
        wanted = null
        owner = null
        end(keepAwake)
        to?.emit(mapOf("type" to "stopped", "reason" to reason))
    }

    private fun end(keepAwake: Boolean = false) {
        if (ended) return
        ended = true
        if (running === this) running = null
        fused.removeLocationUpdates(callback)
        if (!keepAwake) FixWakeLock.release()
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    internal companion object {
        const val ACTION_STOP = "com.thanhbk.presence_location.STOP"

        private var running: PresenceLocationService? = null

        /** What Dart wants now; null = stopped. The service reads it when it comes up. */
        private var wanted: PresenceConfig? = null

        /** The engine that started the service and gets its events. */
        private var owner: PresenceLocationPlugin? = null

        fun start(context: Context, by: PresenceLocationPlugin, config: PresenceConfig) {
            owner = by
            wanted = config
            val service = running
            if (service != null) {
                service.apply(config)
                return
            }
            try {
                context.startService(Intent(context, PresenceLocationService::class.java))
            } catch (e: IllegalStateException) {
                // The app is not open (Android 8+). Dart tries again when it is.
                Log.w(TAG, "start refused: ${e.javaClass.simpleName}")
                wanted = null
                owner = null
                by.emit(mapOf("type" to "stopped", "reason" to "stoppedBySystem"))
            }
        }

        /** Changes a running service; does nothing when it is stopped. */
        fun setConfig(by: PresenceLocationPlugin, config: PresenceConfig) {
            if (owner !== by || wanted == null) return
            wanted = config
            running?.apply(config)
        }

        fun stop(by: PresenceLocationPlugin) {
            if (owner !== by) return
            owner = null
            wanted = null
            // Not up yet: onStartCommand finds nothing wanted and ends.
            running?.end()
        }
    }
}

private fun PresenceConfig.sameNotice(other: PresenceConfig) =
    title == other.title && body == other.body && stopLabel == other.stopLabel

private fun PresenceConfig.sameRequest(other: PresenceConfig) =
    intervalMs == other.intervalMs &&
        minDistanceM == other.minDistanceM &&
        priority == other.priority

/** Keeps the CPU up while Dart handles a fix: until its `done`, 10 seconds at most. */
internal object FixWakeLock {
    private const val TIMEOUT_MS = 10_000L

    private var lock: PowerManager.WakeLock? = null

    /** Fixes Dart has not finished with. */
    private var pending = 0

    fun acquire(context: Context) {
        val held = lock ?: context.getSystemService(PowerManager::class.java)
            ?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "photobooking:presence")
            ?.apply { setReferenceCounted(false) }
            ?.also { lock = it }
            ?: return
        // After a timeout the missing `done`s no longer count.
        if (!held.isHeld) pending = 0
        pending++
        held.acquire(TIMEOUT_MS)
    }

    fun done() {
        if (pending > 0) pending--
        if (pending == 0) release()
    }

    fun release() {
        pending = 0
        lock?.let { if (it.isHeld) it.release() }
    }
}

internal object PresenceNotifications {
    const val ONGOING_ID = 19301
    private const val PROMPT_ID = 19302
    private const val CHANNEL = "presence"

    /** The app's own channel with sound; MainActivity creates it. */
    private const val PROMPT_CHANNEL = "default"

    fun ongoing(context: Context, config: PresenceConfig): Notification {
        createChannel(context, config.channelName)
        val stop = PendingIntent.getService(
            context,
            0,
            Intent(context, PresenceLocationService::class.java)
                .setAction(PresenceLocationService.ACTION_STOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        return NotificationCompat.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.presence_location_notification)
            .setContentTitle(config.title)
            .setContentText(config.body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(config.body))
            .setContentIntent(openApp(context))
            .addAction(0, config.stopLabel, stop)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setShowWhen(false)
            .build()
    }

    fun update(context: Context, config: PresenceConfig) =
        notify(context, null, ONGOING_ID, ongoing(context, config))

    fun prompt(context: Context, title: String, body: String) = notify(
        context,
        // One per question, so the low battery does not replace "still there?".
        title,
        PROMPT_ID,
        NotificationCompat.Builder(context, PROMPT_CHANNEL)
            .setSmallIcon(R.drawable.presence_location_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setContentIntent(openApp(context))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .build(),
    )

    /** Without the notification permission Android shows nothing; nothing is thrown. */
    @SuppressLint("MissingPermission")
    private fun notify(context: Context, tag: String?, id: Int, notification: Notification) =
        NotificationManagerCompat.from(context).notify(tag, id, notification)

    private fun openApp(context: Context): PendingIntent? =
        context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
            PendingIntent.getActivity(
                context,
                0,
                it,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
        }

    private fun createChannel(context: Context, name: String) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(CHANNEL, name, NotificationManager.IMPORTANCE_LOW)
        channel.setSound(null, null)
        channel.enableVibration(false)
        channel.setShowBadge(false)
        context.getSystemService(NotificationManager::class.java)
            ?.createNotificationChannel(channel)
    }
}
