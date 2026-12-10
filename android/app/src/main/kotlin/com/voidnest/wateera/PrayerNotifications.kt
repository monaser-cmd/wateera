package com.voidnest.wateera

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

/**
 * عقد wateera/notify.
 *
 * status            -> "granted" | "denied"
 * requestPermission -> يطلب إذن الإشعارات (أندرويد 13+)
 * schedule          -> [{ id, at (ms), title, body }] يضبط منبهات مضبوطة
 * cancelAll         -> يلغي كل المنبهات
 *
 * كل حاجة أصلية هنا، من غير بلجن إشعارات خارجي، عشان الأبلكيشن يفضل
 * بلا اعتماديات إضافية تحتاج ترقية مع كل نسخة فلاتر.
 */
class PrayerNotifications(
    private val context: Context,
    private val activity: Activity?
) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "wateera/notify"
        const val NOTIFICATION_CHANNEL_ID = "wateera_prayers"
        const val TICKER_CHANNEL_ID = "wateera_ticker"

        /** حالة الإشعار الدائم، عشان ترجع بعد إعادة تشغيل الجهاز. */
        private const val TICKER_PREFS = "wateera_ticker"
        private const val KEY_TICKER_TITLE = "title"
        private const val KEY_TICKER_AT = "at"
        const val TICKER_NOTIFICATION_ID = 4202
        const val PREFS = "wateera_notifications"
        const val KEY_SCHEDULE = "schedule"

        fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val manager = context.getSystemService(NotificationManager::class.java) ?: return
            if (manager.getNotificationChannel(NOTIFICATION_CHANNEL_ID) != null) return
            val channel = NotificationChannel(
                NOTIFICATION_CHANNEL_ID,
                "أوقات الصلاة",
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "تنبيه واحد عند دخول وقت كل صلاة"
                setShowBadge(false)
            }
            manager.createNotificationChannel(channel)
        }

        /** قناة الإشعار الدائم: صامتة تمامًا، مفيش صوت ولا اهتزاز ولا badge. */
        fun ensureTickerChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val manager = context.getSystemService(NotificationManager::class.java) ?: return
            if (manager.getNotificationChannel(TICKER_CHANNEL_ID) != null) return
            val channel = NotificationChannel(
                TICKER_CHANNEL_ID,
                "الصلاة الجاية",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "إشعار دائم صامت بالصلاة الجاية والوقت الباقي عليها"
                setShowBadge(false)
                setSound(null, null)
                enableVibration(false)
            }
            manager.createNotificationChannel(channel)
        }

        fun showTicker(context: Context, title: String, atMs: Long) {
            ensureTickerChannel(context)
            val manager = context.getSystemService(NotificationManager::class.java) ?: return
            val open = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            var flags = PendingIntent.FLAG_UPDATE_CURRENT
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                flags = flags or PendingIntent.FLAG_IMMUTABLE
            }
            val pending = PendingIntent.getActivity(context, 1, open, flags)
            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(context, TICKER_CHANNEL_ID)
            } else {
                Notification.Builder(context)
            }
            builder
                .setSmallIcon(R.drawable.ic_stat_wateera)
                .setContentTitle(title)
                .setContentText("باقي على الصلاة")
                .setContentIntent(pending)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setShowWhen(true)
                .setWhen(atMs)
                .setUsesChronometer(true)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                builder.setChronometerCountDown(true)
            }
            context.getSharedPreferences(TICKER_PREFS, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_TICKER_TITLE, title)
                .putLong(KEY_TICKER_AT, atMs)
                .apply()
            manager.notify(TICKER_NOTIFICATION_ID, builder.build())
        }

        fun hideTicker(context: Context) {
            context.getSharedPreferences(TICKER_PREFS, Context.MODE_PRIVATE)
                .edit()
                .clear()
                .apply()
            val manager = context.getSystemService(NotificationManager::class.java) ?: return
            manager.cancel(TICKER_NOTIFICATION_ID)
        }

        /**
         * بعد إعادة تشغيل الجهاز أو تحديث التطبيق، الإشعار الدائم بيرجع من
         * الحالة المحفوظة — بدونه المستخدم بيفقد العداد لحد ما يفتح التطبيق.
         */
        fun restoreTicker(context: Context) {
            val prefs = context.getSharedPreferences(TICKER_PREFS, Context.MODE_PRIVATE)
            val title = prefs.getString(KEY_TICKER_TITLE, null)
            val atMs = prefs.getLong(KEY_TICKER_AT, 0L)
            if (title.isNullOrEmpty() || atMs <= System.currentTimeMillis()) {
                hideTicker(context)
                return
            }
            if (!hasPermission(context)) return
            showTicker(context, title, atMs)
        }

        fun hasPermission(context: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
            return context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                PackageManager.PERMISSION_GRANTED
        }

        fun alarmManager(context: Context): AlarmManager? =
            context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager

        fun pendingIntent(context: Context, id: Int): PendingIntent {
            val intent = Intent(context, PrayerAlarmReceiver::class.java).apply {
                putExtra("id", id)
            }
            var flags = PendingIntent.FLAG_UPDATE_CURRENT
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                flags = flags or PendingIntent.FLAG_IMMUTABLE
            }
            return PendingIntent.getBroadcast(context, id, intent, flags)
        }

        fun setAlarm(context: Context, id: Int, at: Long) {
            val manager = alarmManager(context) ?: return
            val pending = pendingIntent(context, id)
            val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                manager.canScheduleExactAlarms()
            try {
                if (exact) {
                    manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
                } else {
                    manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
                }
            } catch (_: SecurityException) {
                manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
            }
        }

        fun cancelAlarm(context: Context, id: Int) {
            alarmManager(context)?.cancel(pendingIntent(context, id))
        }

        /** بيحفظ الجدول عشان يتعاد ضبطه بعد إعادة تشغيل الجهاز. */
        fun saveSchedule(context: Context, schedule: JSONArray) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_SCHEDULE, schedule.toString())
                .apply()
        }

        fun loadSchedule(context: Context): JSONArray {
            val raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getString(KEY_SCHEDULE, null) ?: return JSONArray()
            return try {
                JSONArray(raw)
            } catch (_: Exception) {
                JSONArray()
            }
        }

        fun rescheduleFromStorage(context: Context) {
            val now = System.currentTimeMillis()
            val schedule = loadSchedule(context)
            for (index in 0 until schedule.length()) {
                val item = schedule.optJSONObject(index) ?: continue
                val at = item.optLong("at", 0L)
                if (at <= now) continue
                setAlarm(context, item.optInt("id", index + 1), at)
            }
        }

        fun show(context: Context, title: String, body: String) {
            ensureChannel(context)
            val manager = context.getSystemService(NotificationManager::class.java) ?: return
            val open = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            var flags = PendingIntent.FLAG_UPDATE_CURRENT
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                flags = flags or PendingIntent.FLAG_IMMUTABLE
            }
            val pending = PendingIntent.getActivity(context, 0, open, flags)
            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(context, NOTIFICATION_CHANNEL_ID)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(context)
            }
            val notification = builder
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(Notification.BigTextStyle().bigText(body))
                .setSmallIcon(R.drawable.ic_stat_wateera)
                .setContentIntent(pending)
                .setAutoCancel(true)
                .build()
            manager.notify(title.hashCode(), notification)
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status" -> result.success(if (hasPermission(context)) "granted" else "denied")
            "requestPermission" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                    !hasPermission(context) &&
                    activity != null
                ) {
                    activity.requestPermissions(
                        arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                        REQUEST_CODE
                    )
                }
                result.success(hasPermission(context))
            }
            "ticker" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                if (!enabled) {
                    hideTicker(context)
                } else {
                    showTicker(
                        context,
                        call.argument<String>("title") ?: "",
                        (call.argument<Number>("atMs") ?: 0).toLong()
                    )
                }
                result.success(null)
            }
            "schedule" -> {
                val raw = call.argument<List<Map<String, Any?>>>("items") ?: emptyList()
                // نلغي الجدول القديم الأول، عشان مفيش منبه قديم يفضل معلّق.
                val previous = loadSchedule(context)
                for (index in 0 until previous.length()) {
                    val item = previous.optJSONObject(index) ?: continue
                    cancelAlarm(context, item.optInt("id", index + 1))
                }
                val schedule = JSONArray()
                var scheduled = 0
                val now = System.currentTimeMillis()
                for ((index, item) in raw.withIndex()) {
                    val at = (item["at"] as? Number)?.toLong() ?: continue
                    val id = (item["id"] as? Number)?.toInt() ?: (index + 1)
                    if (at <= now) continue
                    setAlarm(context, id, at)
                    schedule.put(
                        JSONObject().apply {
                            put("id", id)
                            put("at", at)
                            put("title", item["title"] as? String ?: "وقت الصلاة")
                            put("body", item["body"] as? String ?: "")
                        }
                    )
                    scheduled += 1
                }
                saveSchedule(context, schedule)
                result.success(scheduled)
            }
            "cancelAll" -> {
                val schedule = loadSchedule(context)
                for (index in 0 until schedule.length()) {
                    val item = schedule.optJSONObject(index) ?: continue
                    cancelAlarm(context, item.optInt("id", index + 1))
                }
                saveSchedule(context, JSONArray())
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private val REQUEST_CODE = 9001
}
