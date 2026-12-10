package com.voidnest.wateera

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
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
        const val KEY_SESSIONS = "sessions"

        fun store(context: Context, prayer: String, time: String, remaining: String, sessions: String) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_PRAYER, prayer)
                .putString(KEY_TIME, time)
                .putString(KEY_REMAINING, remaining)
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
            views.setTextViewText(
                R.id.widget_remaining,
                prefs.getString(KEY_REMAINING, "") ?: ""
            )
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
