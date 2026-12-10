import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// قراءة بوصلة واحدة من حساسات الجهاز.
class CompassReading {
  const CompassReading({
    required this.azimuthDegrees,
    required this.tiltDegrees,
    this.accuracy = 0,
    this.magneticAzimuthDegrees = 0,
    this.declinationDegrees = 0,
  });

  /// سمت الجهاز بالدرجات من الشمال الحقيقي.
  final double azimuthDegrees;

  /// السمت الخام من الحساس (شمال مغناطيسي).
  final double magneticAzimuthDegrees;

  /// الفرق بين الشمال المغناطيسي والحقيقي في مكان المستخدم، من GeomagneticField.
  final double declinationDegrees;

  /// بيقرأ النداء الجاي من الطرف الأصلي. بيرجع null لو مفيش سمت.
  static CompassReading? fromPlatform(Object? arguments) {
    if (arguments is! Map) return null;
    final num? azimuth = arguments['azimuth'] as num?;
    if (azimuth == null) return null;
    final double magnetic = azimuth.toDouble();
    final double declination = (arguments['declination'] as num?)?.toDouble() ?? 0;
    return CompassReading(
      azimuthDegrees: trueNorthAzimuth(magneticAzimuth: magnetic, declinationDegrees: declination),
      magneticAzimuthDegrees: magnetic,
      declinationDegrees: declination,
      tiltDegrees: (arguments['tilt'] as num?)?.toDouble() ?? 0,
      accuracy: (arguments['accuracy'] as num?)?.toInt() ?? 0,
    );
  }

  /// ميل الجهاز عن الأفق. الميل الكبير بيخلي السمت غير موثوق.
  final double tiltDegrees;

  /// دقة الحساس (SENSOR_STATUS_*) زي ما رجّعها أندرويد.
  final int accuracy;
}

enum CompassStatus {
  /// الحساس شغّال وبيبعت قراءات.
  ready,

  /// الجهاز مفيهوش بوصلة (أو المنصة مش مدعومة).
  unsupported,
}

/// عقد الحساسات: قناة `wateera/sensors`.
///
/// الطرف الأصلي بيرد على:
///  - `start` → "ok" لو فيه بوصلة، "unsupported" لو مفيش.
///  - `stop`  → يوقف الاستماع.
///
/// وبيبلّغ Flutter بنداء `reading` ومعاه `{azimuth, declination, tilt, accuracy}`.
/// `azimuth` شمال مغناطيسي، و`declination` انحراف المكان؛ Dart بيجمعهم.
abstract class CompassService {
  Future<CompassStatus> start(
    void Function(CompassReading reading) onReading, {
    double? latitude,
    double? longitude,
  });
  Future<void> stop();
}

class PlatformCompassService implements CompassService {
  PlatformCompassService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('wateera/sensors');

  final MethodChannel _channel;
  void Function(CompassReading reading)? _onReading;

  Future<void> _handle(MethodCall call) async {
    if (call.method != 'reading') return;
    final CompassReading? reading = CompassReading.fromPlatform(call.arguments);
    if (reading == null) return;
    _onReading?.call(reading);
  }

  @override
  Future<CompassStatus> start(
    void Function(CompassReading reading) onReading, {
    double? latitude,
    double? longitude,
  }) async {
    if (!Platform.isAndroid && !Platform.isIOS) return CompassStatus.unsupported;
    // التسجيل هنا مش في الـconstructor: في اختبارات الوحدة مفيش binary messenger،
    // وsetMethodCallHandler بيرمي assertion قبل ما الويدجتس تتبني.
    _channel.setMethodCallHandler(_handle);
    _onReading = onReading;
    try {
      final String? reply = await _channel.invokeMethod<String>('start', <String, dynamic>{
        'latitude': ?latitude,
        'longitude': ?longitude,
      });
      if (reply == 'ok') return CompassStatus.ready;
      _onReading = null;
      return CompassStatus.unsupported;
    } on MissingPluginException {
      _onReading = null;
      return CompassStatus.unsupported;
    } on PlatformException catch (error) {
      debugPrint('sensors: ${error.code}');
      _onReading = null;
      return CompassStatus.unsupported;
    }
  }

  @override
  Future<void> stop() async {
    _onReading = null;
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      // مفيش طرف أصلي: مفيش حساس شغّال أصلاً.
    } on PlatformException {
      // وقّفنا الاستماع من ناحية Dart، وده اللي بيهم.
    }
  }
}

/// الشمال الحقيقي = الشمال المغناطيسي + الانحراف في مكان المستخدم، ملفوف على 0..360.
double trueNorthAzimuth({required double magneticAzimuth, required double declinationDegrees}) {
  final double raw = (magneticAzimuth + declinationDegrees) % 360;
  return raw < 0 ? raw + 360 : raw;
}

/// زاوية إبرة القبلة على الشاشة: القبلة ناقص سمت الجهاز، ملفوفة على 0..360.
double qiblaBearing({required double qiblaDegrees, required double deviceAzimuth}) {
  final double raw = (qiblaDegrees - deviceAzimuth) % 360;
  return raw < 0 ? raw + 360 : raw;
}

/// الموبايل لازم يكون قريب من الأفق عشان السمت يبقى معقول.
bool isDeviceLevel(double tiltDegrees) => tiltDegrees.abs() <= 25;
