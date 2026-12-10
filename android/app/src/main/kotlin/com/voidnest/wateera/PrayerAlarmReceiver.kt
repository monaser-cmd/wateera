package com.voidnest.wateera

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** بيصحى وقت الصلاة ويطلّع الإشعار. */
class PrayerAlarmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra("id", 0)
        val schedule = PrayerNotifications.loadSchedule(context)
        var title = "وقت الصلاة"
        var body = "خد وقفة قصيرة، وبعدها كمّل."
        for (index in 0 until schedule.length()) {
            val item = schedule.optJSONObject(index) ?: continue
            if (item.optInt("id", -1) == id) {
                title = item.optString("title", title)
                body = item.optString("body", body)
                break
            }
        }
        if (!PrayerNotifications.hasPermission(context)) return
        PrayerNotifications.show(context, title, body)
    }
}
