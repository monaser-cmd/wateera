package com.voidnest.wateera

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        // قناة الهدوء: الوصول للاستخدام + خدمة خلفية + شاشة فوق التطبيقات.
        MethodChannel(messenger, QuietModeHandler.CHANNEL).setMethodCallHandler(
            QuietModeHandler(applicationContext)
        )

        // قناة النسخة الاحتياطية: حفظ ملف JSON في التنزيلات.
        MethodChannel(messenger, BackupBridge.CHANNEL).setMethodCallHandler(
            BackupBridge(applicationContext)
        )

        // قناة الويدجت: الصلاة الجاية والباقي عليها وجلسات النهارده.
        MethodChannel(messenger, WidgetBridge.CHANNEL).setMethodCallHandler(
            WidgetBridge(applicationContext)
        )

        // قناة الإشعارات: وقت كل صلاة، والتطبيق مقفول.
        MethodChannel(messenger, PrayerNotifications.CHANNEL).setMethodCallHandler(
            PrayerNotifications(applicationContext, this)
        )
    }
}
