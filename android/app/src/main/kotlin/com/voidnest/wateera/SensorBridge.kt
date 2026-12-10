package com.voidnest.wateera

import android.content.Context
import android.hardware.Sensor
import android.hardware.GeomagneticField
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.math.abs
import kotlin.math.acos
import kotlin.math.atan2
import kotlin.math.sqrt

/**
 * قناة الحساسات: بوصلة القبلة.
 *
 * بنفضّل ROTATION_VECTOR (أدق وأثبت)، ولو مش موجود بنجمع ACCELEROMETER + MAGNETOMETER.
 * السمت والميل بيتحسبوا هنا وبيتبعتوا لـDart في نداء `reading`.
 *
 * الاستماع بيتقفل أول ما Flutter ينادي `stop` أو لما الشاشة تتقفل — مفيش حساس شغّال
 * في الخلفية.
 */
class SensorBridge(private val context: Context) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "wateera/sensors"
        private const val MIN_INTERVAL_US = 60_000 // ~16 قراءة في الثانية
    }

    private val handler = Handler(Looper.getMainLooper())
    private var channel: MethodChannel? = null
    private var manager: SensorManager? = null
    private var rotationSensor: Sensor? = null
    private var accelerometer: Sensor? = null
    private var magnetometer: Sensor? = null
    private var listening = false

    private var lastAzimuth: Double? = null
    private var declination = 0.0
    private var declinationAt = 0L
    private var latitude: Double? = null
    private var longitude: Double? = null
    private var lastTilt: Double? = null
    private var lastAccuracy = 0
    private var lastSentAt = 0L

    private val gravity = FloatArray(3)
    private val geomagnetic = FloatArray(3)
    private val rotationMatrix = FloatArray(9)
    private val orientation = FloatArray(3)

    fun attach(channel: MethodChannel) {
        this.channel = channel
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> {
                latitude = call.argument<Double>("latitude")
                longitude = call.argument<Double>("longitude")
                refreshDeclination()
                result.success(if (start()) "ok" else "unsupported")
            }
            "stop" -> {
                stop()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /**
     * الانحراف المغناطيسي في مكان المستخدم. الحساس بيرجّع شمال مغناطيسي،
     * والقبلة متحسوبة من الشمال الحقيقي، فمن غير الرقم ده الإبرة بتغلط
     * بحوالي ٤-٦ درجات في مصر وأكتر في أماكن تانية.
     */
    private fun refreshDeclination() {
        val lat = latitude ?: return
        val lon = longitude ?: return
        val now = System.currentTimeMillis()
        if (now - declinationAt < 10 * 60 * 1000L) return
        declination = try {
            GeomagneticField(lat.toFloat(), lon.toFloat(), 0f, now).declination.toDouble()
        } catch (error: Throwable) {
            0.0
        }
        declinationAt = now
    }

    private fun start(): Boolean {
        val sensors = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
            ?: return false
        manager = sensors
        rotationSensor = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        accelerometer = sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        magnetometer = sensors.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)

        val hasRotation = rotationSensor != null
        val hasClassic = accelerometer != null && magnetometer != null
        if (!hasRotation && !hasClassic) return false

        stop()
        listening = true
        if (hasRotation) {
            sensors.registerListener(listener, rotationSensor, MIN_INTERVAL_US, handler)
        } else {
            sensors.registerListener(listener, accelerometer, MIN_INTERVAL_US, handler)
            sensors.registerListener(listener, magnetometer, MIN_INTERVAL_US, handler)
        }
        return true
    }

    private fun stop() {
        if (!listening) return
        listening = false
        try {
            manager?.unregisterListener(listener)
        } catch (_: IllegalArgumentException) {
        }
        lastAzimuth = null
        lastTilt = null
    }

    private val listener = object : SensorEventListener {
        override fun onSensorChanged(event: SensorEvent) {
            if (!listening) return

            when (event.sensor.type) {
                Sensor.TYPE_ROTATION_VECTOR -> {
                    SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
                    SensorManager.getOrientation(rotationMatrix, orientation)
                    lastAzimuth = normalize(Math.toDegrees(orientation[0].toDouble()))
                    lastTilt = tiltFromMatrix(rotationMatrix)
                }
                Sensor.TYPE_ACCELEROMETER -> {
                    System.arraycopy(event.values, 0, gravity, 0, 3)
                    lastTilt = tiltFromGravity(gravity)
                    if (magnetometer != null) return
                }
                Sensor.TYPE_MAGNETIC_FIELD -> {
                    System.arraycopy(event.values, 0, geomagnetic, 0, 3)
                    if (gravity.all { it == 0f }) return
                    if (!SensorManager.getRotationMatrix(
                            rotationMatrix, null, gravity, geomagnetic
                        )
                    ) return
                    SensorManager.getOrientation(rotationMatrix, orientation)
                    lastAzimuth = normalize(Math.toDegrees(orientation[0].toDouble()))
                }
                else -> return
            }

            lastAccuracy = accuracyOf(event.accuracy)
            send()
        }

        override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
            lastAccuracy = accuracyOf(accuracy)
        }
    }

    private fun send() {
        val azimuth = lastAzimuth ?: return
        val now = System.currentTimeMillis()
        refreshDeclination()
        // ٥٠ مللي ثانية كفاية للإبرة: أسرع من كده استهلاك بطارية على الفاضي.
        if (now - lastSentAt < 50) return
        lastSentAt = now
        handler.post {
            channel?.invokeMethod(
                "reading",
                mapOf(
                    "azimuth" to azimuth,
                    "declination" to declination,
                    "tilt" to (lastTilt ?: 0.0),
                    "accuracy" to lastAccuracy
                )
            )
        }
    }

    private fun accuracyOf(accuracy: Int): Int = when (accuracy) {
        SensorManager.SENSOR_STATUS_ACCURACY_HIGH -> 3
        SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM -> 2
        SensorManager.SENSOR_STATUS_ACCURACY_LOW -> 1
        else -> 0
    }

    private fun normalize(degrees: Double): Double {
        var value = degrees % 360.0
        if (value < 0) value += 360.0
        return value
    }

    /** الميل من مصفوفة الدوران: الزاوية بين محور الجهاز Z والجاذبية. */
    private fun tiltFromMatrix(matrix: FloatArray): Double {
        // العمود التالت من المصفوفة هو اتجاه Z بتاع الجهاز في إحداثيات الأرض.
        val zUp = matrix[6] * matrix[6] + matrix[7] * matrix[7] + matrix[8] * matrix[8]
        if (zUp <= 0f) return 0.0
        val vertical = abs(matrix[8]) / sqrt(zUp.toDouble())
        return Math.toDegrees(acos(vertical.coerceIn(-1.0, 1.0)))
    }

    private fun tiltFromGravity(values: FloatArray): Double {
        val magnitude = sqrt(
            (values[0] * values[0] + values[1] * values[1] + values[2] * values[2]).toDouble()
        )
        if (magnitude == 0.0) return 0.0
        val vertical = abs(values[2]) / magnitude
        return Math.toDegrees(acos(vertical.coerceIn(-1.0, 1.0)))
    }
}
