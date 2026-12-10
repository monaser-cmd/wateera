package com.voidnest.wateera

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper

/**
 * خدمة الهدوء: بتشتغل في الخلفية طول الجلسة، وبتشوف التطبيق اللي في المقدمة،
 * ولو كان من التطبيقات الممنوعة بتحط شاشة هادية فوقه.
 *
 * الاعتماد على UsageStats مش على Accessibility، عشان Accessibility بتحتاج
 * مراجعة خاصة في المتجر وبتقفل تطبيقات كتير.
 */
class QuietSessionService : Service() {

    companion object {
        const val ACTION_START = "com.voidnest.wateera.quiet.START"
        const val ACTION_STOP = "com.voidnest.wateera.quiet.STOP"
        const val EXTRA_PACKAGES = "blocked_packages"

        private const val CHANNEL_ID = "wateera_quiet"
        private const val NOTIFICATION_ID = 4101
        private const val POLL_MS = 1200L

        @Volatile
        var isRunning: Boolean = false
            private set

        /** بينده لما المستخدم يدوس "إنهاء الهدوء" من الشاشة. */
        var onEndRequested: (() -> Unit)? = null

        fun start(context: Context, packages: List<String>) {
            val intent = Intent(context, QuietSessionService::class.java).apply {
                action = ACTION_START
                putStringArrayListExtra(EXTRA_PACKAGES, ArrayList(packages))
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            // لو الخدمة قافلة أصلاً (المستخدم أنهى الهدوء من الشاشة) مفيش
            // داعي نبدأها من تاني عشان نقولها قفي.
            if (!isRunning) return
            context.startService(
                Intent(context, QuietSessionService::class.java).apply { action = ACTION_STOP }
            )
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private lateinit var usageStats: UsageStatsManager
    private var blocked: Set<String> = emptySet()
    private var overlay: QuietOverlay? = null
    private var covering: String? = null

    private val poller = object : Runnable {
        override fun run() {
            tick()
            handler.postDelayed(this, POLL_MS)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        usageStats = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        createChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            teardown()
            stopSelf()
            return START_NOT_STICKY
        }

        val packages = intent?.getStringArrayListExtra(EXTRA_PACKAGES) ?: ArrayList()
        blocked = packages.toSet()
        isRunning = true

        startForeground(NOTIFICATION_ID, buildNotification())
        handler.removeCallbacks(poller)
        handler.post(poller)
        return START_STICKY
    }

    private fun tick() {
        val foreground = currentForegroundPackage()
        val shouldCover = foreground != null &&
            foreground != packageName &&
            blocked.contains(foreground)

        if (shouldCover) {
            if (covering != foreground) {
                covering = foreground
                showOverlay()
            }
        } else if (covering != null) {
            covering = null
            hideOverlay()
        }
    }

    private fun currentForegroundPackage(): String? {
        val now = System.currentTimeMillis()
        return try {
            val events: UsageEvents = usageStats.queryEvents(now - 6000L, now)
            val event = UsageEvents.Event()
            var lastPackage: String? = null
            var lastStamp = 0L
            while (events.hasNextEvent()) {
                events.getNextEvent(event)
                val type = event.eventType
                val foregroundEvent = type == UsageEvents.Event.MOVE_TO_FOREGROUND ||
                    (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
                        type == UsageEvents.Event.ACTIVITY_RESUMED)
                if (foregroundEvent && event.timeStamp >= lastStamp) {
                    lastStamp = event.timeStamp
                    lastPackage = event.packageName
                }
            }
            lastPackage
        } catch (_: Exception) {
            null
        }
    }

    private fun showOverlay() {
        if (!android.provider.Settings.canDrawOverlays(this)) return
        if (overlay == null) {
            overlay = QuietOverlay(this) {
                onEndRequested?.invoke()
                teardown()
                stopSelf()
            }
        }
        overlay?.show()
    }

    private fun hideOverlay() {
        overlay?.hide()
    }

    private fun teardown() {
        isRunning = false
        covering = null
        handler.removeCallbacks(poller)
        overlay?.hide()
        overlay = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }

    override fun onDestroy() {
        teardown()
        super.onDestroy()
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java) ?: return
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "الهدوء",
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = "بيبان وقت الجلسة عشان تعرف إن الهدوء شغّال"
            setShowBadge(false)
        }
        manager.createNotificationChannel(channel)
    }

    private fun buildNotification(): Notification {
        val open = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pending = PendingIntent.getActivity(
            this,
            0,
            open,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setContentTitle("الهدوء شغّال")
            .setContentText("بنحمي تركيزك لحد آخر الجلسة")
            .setSmallIcon(R.drawable.ic_stat_wateera)
            .setContentIntent(pending)
            .setOngoing(true)
            .build()
    }
}
