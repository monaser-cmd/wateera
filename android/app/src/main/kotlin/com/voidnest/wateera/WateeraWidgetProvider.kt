package com.voidnest.wateera

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.widget.RemoteViews

/**
 * ويدجت الشاشة الرئيسية: الصلاة الجاية، وقتها، والباقي عليها، وجلسات النهارده.
 * الفلاتر بتبعت القيم عبر قناة wateera/widget، والويدجت بيرسمها من غير ما يفتح التطبيق.
 */
class WateeraWidgetProvider : AppWidgetProvider() {

    companion object {
        const val PREFS = "wateera_widget"
        const val KEY_PRAYER = "prayer"
        const val KEY_TIME = "time"
        const val KEY_REMAINING = "remaining"
        const val KEY_REMAINING_MS = "remaining_ms"
        const val KEY_END_AT_MS = "end_at_ms"
        const val KEY_SESSIONS = "sessions"

        fun store(
            context: Context,
            prayer: String,
            time: String,
            remaining: String,
            remainingMs: Long,
            sessions: String,
        ) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_PRAYER, prayer)
                .putString(KEY_TIME, time)
                .putString(KEY_REMAINING, remaining)
                .putLong(KEY_REMAINING_MS, remainingMs)
                // وقت مطلق على ساعة الحيط: elapsedRealtime بيرجع صفر بعد إعادة
                // تشغيل الجهاز، فمينفعش نبني عليه.
                .putLong(
                    KEY_END_AT_MS,
                    if (remainingMs >= 0L) System.currentTimeMillis() + remainingMs else -1L
                )
                .putString(KEY_SESSIONS, sessions)
                .apply()
        }

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val ids = manager.getAppWidgetIds(
                ComponentName(context, WateeraWidgetProvider::class.java)
            )
            if (ids.isEmpty()) return
            for (id in ids) {
                manager.updateAppWidget(id, buildViews(context))
            }
        }

        private fun buildViews(context: Context): RemoteViews {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val views = RemoteViews(context.packageName, R.layout.wateera_widget)
            views.setTextViewText(
                R.id.widget_prayer,
                prefs.getString(KEY_PRAYER, "وتيرة") ?: "وتيرة"
            )
            views.setTextViewText(
                R.id.widget_time,
                prefs.getString(KEY_TIME, "--:--") ?: "--:--"
            )
            // Chronometer بيعد بنفسه من غير ما التطبيق يشتغل، فمبيتجمدش.
            val endAtMs = prefs.getLong(KEY_END_AT_MS, -1L)
            val remainingMs = if (endAtMs > 0L) {
                (endAtMs - System.currentTimeMillis()).coerceAtLeast(0L)
            } else {
                prefs.getLong(KEY_REMAINING_MS, -1L)
            }
            if (remainingMs >= 0L) {
                views.setChronometer(
                    R.id.widget_remaining,
                    SystemClock.elapsedRealtime() + remainingMs,
                    "فاضل %s",
                    true
                )
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    views.setChronometerCountDown(R.id.widget_remaining, true)
                }
            } else {
                views.setChronometer(R.id.widget_remaining, SystemClock.elapsedRealtime(), null, false)
            }
            views.setTextViewText(
                R.id.widget_sessions,
                prefs.getString(KEY_SESSIONS, "") ?: ""
            )
            val open = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            var flags = PendingIntent.FLAG_UPDATE_CURRENT
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                flags = flags or PendingIntent.FLAG_IMMUTABLE
            }
            views.setOnClickPendingIntent(
                R.id.widget_label,
                PendingIntent.getActivity(context, 0, open, flags)
            )
            return views
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, buildViews(context))
        }
    }
}
