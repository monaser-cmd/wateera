package com.voidnest.wateera

import android.app.AppOpsManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.provider.Settings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * الطرف الأصلي لعقد wateera/quiet.
 *
 * status        -> "active" | "ready" | "needsAccess"
 * requestAccess -> يفتح شاشة إذن الوصول للاستخدام وشاشة الرسم فوق التطبيقات
 * start         -> { blockedPackages: List<String> } يبدأ خدمة الجلسة
 * stop          -> يوقف الخدمة ويشيل الشاشة
 */
class QuietModeHandler(
    private val context: Context,
    private val channel: MethodChannel,
) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "wateera/quiet"
    }

    init {
        // الشاشة الهادية فوق التطبيق بتنهي الهدوء محليًا؛ من غير السطر ده
        // Flutter مكانش بيعرف، فالجلسة كانت تفضل شغالة بحالة قديمة.
        QuietSessionService.onEndRequested = { notifyEndRequested() }
    }

    private fun notifyEndRequested() {
        Handler(Looper.getMainLooper()).post {
            try {
                channel.invokeMethod("onEndRequested", null)
            } catch (_: Exception) {
                // المحرك قفل قبل ما الإشارة توصل — مش مشكلة، مفيش جلسة تتحفظ.
            }
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status" -> result.success(status())
            "requestAccess" -> {
                openSettings()
                result.success(hasUsageAccess() && canDrawOverlays())
            }
            "start" -> {
                val packages = call.argument<List<String>>("blockedPackages") ?: emptyList()
                if (!hasUsageAccess()) {
                    result.success(false)
                    return
                }
                QuietSessionService.start(context, packages)
                result.success(true)
            }
            "listApps" -> result.success(installedApps())
            "stop" -> {
                QuietSessionService.stop(context)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /**
     * التطبيقات اللي ليها أيقونة في اللانشر.
     * بنستخدم استعلام intent (MAIN/LAUNCHER) مع <queries> في المانيفست،
     * مش QUERY_ALL_PACKAGES، عشان المتجر ميطلبش توضيح لكل التطبيقات.
     */
    private fun installedApps(): List<Map<String, String>> {
        val manager = context.packageManager
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val resolved = try {
            manager.queryIntentActivities(intent, 0)
        } catch (_: Exception) {
            emptyList()
        }
        val seen = HashSet<String>()
        val apps = ArrayList<Map<String, String>>()
        for (info in resolved) {
            val packageName = info.activityInfo?.packageName ?: continue
            if (packageName == context.packageName) continue
            if (!seen.add(packageName)) continue
            val label = try {
                info.loadLabel(manager).toString()
            } catch (_: Exception) {
                packageName
            }
            apps.add(
                mapOf(
                    "package" to packageName,
                    "label" to if (label.isBlank()) packageName else label
                )
            )
        }
        apps.sortWith(compareBy { it["label"]?.lowercase() ?: "" })
        return apps
    }

    private fun status(): String {
        if (QuietSessionService.isRunning) return "active"
        return if (hasUsageAccess() && canDrawOverlays()) "ready" else "needsAccess"
    }

    private fun hasUsageAccess(): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager
            ?: return false
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun canDrawOverlays(): Boolean = Settings.canDrawOverlays(context)

    private fun openSettings() {
        // شاشة الوصول للاستخدام.
        if (!hasUsageAccess()) {
            try {
                val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(intent)
            } catch (_: Exception) {
                // بعض الأجهزة ملهاش الشاشة دي — بنكمل.
            }
        }
        // شاشة الرسم فوق التطبيقات.
        if (!canDrawOverlays()) {
            try {
                val intent = Intent(
                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    Uri.parse("package:${context.packageName}")
                )
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(intent)
            } catch (_: Exception) {
            }
        }
    }
}
