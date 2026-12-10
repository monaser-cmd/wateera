package com.voidnest.wateera

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private var locationBridge: LocationBridge? = null

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        locationBridge?.onRequestPermissionsResult(requestCode, grantResults)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        // قناة الهدوء: الوصول للاستخدام + خدمة خلفية + شاشة فوق التطبيقات.
        // بنمرر القناة نفسها للمعالج عشان يقدر يبلّغ Flutter لو المستخدم
        // أنهى الهدوء من الشاشة اللي فوق التطبيق.
        val quietChannel = MethodChannel(messenger, QuietModeHandler.CHANNEL)
        quietChannel.setMethodCallHandler(
            QuietModeHandler(applicationContext, quietChannel)
        )

        // قناة النسخة الاحتياطية: حفظ ملف JSON في التنزيلات.
        MethodChannel(messenger, BackupBridge.CHANNEL).setMethodCallHandler(
            BackupBridge(applicationContext)
        )

        // قناة الويدجت: الصلاة الجاية والباقي عليها وجلسات النهارده.
        MethodChannel(messenger, WidgetBridge.CHANNEL).setMethodCallHandler(
            WidgetBridge(applicationContext)
        )

        // قناة الموقع: إحداثيات الجهاز لما المستخدم يدوس «استخدم موقعي».
        val locationBridge = LocationBridge(applicationContext, this)
        MethodChannel(messenger, LocationBridge.CHANNEL).setMethodCallHandler(locationBridge)
        this.locationBridge = locationBridge

        // قناة الحساسات: بوصلة القبلة.
        val sensorChannel = MethodChannel(messenger, SensorBridge.CHANNEL)
        val sensorBridge = SensorBridge(applicationContext)
        sensorBridge.attach(sensorChannel)
        sensorChannel.setMethodCallHandler(sensorBridge)

        // قناة الإشعارات: وقت كل صلاة، والتطبيق مقفول.
        MethodChannel(messenger, PrayerNotifications.CHANNEL).setMethodCallHandler(
            PrayerNotifications(applicationContext, this)
        )
    }
}
