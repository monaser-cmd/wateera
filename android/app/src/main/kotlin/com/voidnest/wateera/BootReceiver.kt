package com.voidnest.wateera

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** بعد إعادة تشغيل الجهاز، منبهات الصلاة بتتعاد من الجدول المحفوظ. */
class BootReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED &&
            intent.action != Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            return
        }
        PrayerNotifications.rescheduleFromStorage(context)
        // العداد الدائم والويدجت بيعتمدوا على وقت مطلق، فبعد إعادة التشغيل
        // لازم يترجعوا من الحالة المحفوظة بدل ما يفضلوا واقفين أو غلط.
        PrayerNotifications.restoreTicker(context)
        WateeraWidgetProvider.updateAll(context)
    }
}
