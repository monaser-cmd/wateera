package com.voidnest.wateera

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * قناة الموقع: بتقرا إحداثيات الجهاز مرة واحدة لما المستخدم يدوس «استخدم موقعي».
 *
 * مش بنتابع الموقع في الخلفية، ومفيش أي تخزين هنا — الإحداثيات بترجع لـFlutter
 * وبس، وهو اللي بيحوّلها لمدينة ويحفظها في إعداداته.
 *
 * الرد: {status: "ok"|"denied"|"noFix", lat, lon, accuracy}
 */
class LocationBridge(
    private val context: Context,
    private val activity: Activity?
) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "wateera/location"
        private const val PERMISSION_REQUEST = 4711
        private const val FIX_TIMEOUT_MS = 10_000L
        private const val MAX_AGE_MS = 5 * 60_000L
    }

    private var pending: MethodChannel.Result? = null
    private val handler = Handler(Looper.getMainLooper())

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "current") {
            result.notImplemented()
            return
        }
        if (!hasPermission()) {
            val act = activity
            if (act == null) {
                result.success(deniedReply())
                return
            }
            pending = result
            act.requestPermissions(
                arrayOf(
                    Manifest.permission.ACCESS_COARSE_LOCATION,
                    Manifest.permission.ACCESS_FINE_LOCATION
                ),
                PERMISSION_REQUEST
            )
            return
        }
        readFix(result)
    }

    /** بيرجع true لو الطلب بتاعنا، عشان MainActivity مايكمّلش لغيره. */
    fun onRequestPermissionsResult(requestCode: Int, grantResults: IntArray): Boolean {
        if (requestCode != PERMISSION_REQUEST) return false
        val result = pending
        pending = null
        if (result == null) return true
        if (!hasPermission()) {
            result.success(deniedReply())
            return true
        }
        readFix(result)
        return true
    }

    private fun hasPermission(): Boolean {
        val fine = context.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION)
        val coarse = context.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION)
        return fine == PackageManager.PERMISSION_GRANTED || coarse == PackageManager.PERMISSION_GRANTED
    }

    private fun readFix(result: MethodChannel.Result) {
        val manager = context.getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        if (manager == null) {
            result.success(noFixReply(null))
            return
        }

        val last = bestLastKnown(manager)
        if (last != null && System.currentTimeMillis() - last.time <= MAX_AGE_MS) {
            result.success(okReply(last))
            return
        }

        var replied = false
        val listener = object : LocationListener {
            override fun onLocationChanged(location: Location) {
                if (replied) return
                replied = true
                handler.removeCallbacksAndMessages(null)
                try {
                    manager.removeUpdates(this)
                } catch (_: SecurityException) {
                }
                result.success(okReply(location))
            }

            override fun onProviderEnabled(provider: String) {}

            override fun onProviderDisabled(provider: String) {}

            override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
        }

        var requested = false
        for (provider in listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)) {
            try {
                if (!manager.isProviderEnabled(provider)) continue
                manager.requestLocationUpdates(provider, 0L, 0f, listener, Looper.getMainLooper())
                requested = true
            } catch (_: SecurityException) {
            } catch (_: IllegalArgumentException) {
            }
        }

        if (!requested) {
            result.success(noFixReply(last))
            return
        }

        handler.postDelayed({
            if (replied) return@postDelayed
            replied = true
            try {
                manager.removeUpdates(listener)
            } catch (_: SecurityException) {
            }
            result.success(noFixReply(last))
        }, FIX_TIMEOUT_MS)
    }

    private fun bestLastKnown(manager: LocationManager): Location? {
        var best: Location? = null
        for (provider in listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)) {
            val location = try {
                manager.getLastKnownLocation(provider)
            } catch (_: SecurityException) {
                null
            } catch (_: IllegalArgumentException) {
                null
            }
            if (location != null && (best == null || location.time > best.time)) best = location
        }
        return best
    }

    private fun okReply(location: Location): Map<String, Any?> = mapOf(
        "status" to "ok",
        "lat" to location.latitude,
        "lon" to location.longitude,
        "accuracy" to if (location.hasAccuracy()) location.accuracy.toDouble() else null
    )

    private fun noFixReply(last: Location?): Map<String, Any?> =
        if (last != null) okReply(last) else mapOf("status" to "noFix")

    private fun deniedReply(): Map<String, Any?> = mapOf("status" to "denied")
}
