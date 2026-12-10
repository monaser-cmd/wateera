package com.voidnest.wateera

import android.content.Context
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** عقد wateera/widget: تحديث ويدجت الشاشة الرئيسية من الفلاتر. */
class WidgetBridge(private val context: Context) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "wateera/widget"
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "update" -> {
                WateeraWidgetProvider.store(
                    context,
                    call.argument<String>("prayer") ?: "",
                    call.argument<String>("time") ?: "",
                    call.argument<String>("remaining") ?: "",
                    (call.argument<Number>("remainingMs") ?: 0).toLong(),
                    call.argument<String>("sessions") ?: ""
                )
                WateeraWidgetProvider.updateAll(context)
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }
}
