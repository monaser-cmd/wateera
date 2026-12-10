import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// نتيجة محاولة قراءة موقع الجهاز.
enum LocationOutcome {
  /// في إحداثيات صالحة.
  resolved,

  /// المستخدم رفض إذن الموقع.
  denied,

  /// الإذن موجود بس مفيش قراءة (GPS مقفول، جوّه مبنى، مهلة).
  unavailable,

  /// المنصة مفيهاش دعم (ديسكتوب، ويب).
  unsupported,
}

class LocationFix {
  const LocationFix({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
  });

  final double latitude;
  final double longitude;
  final double? accuracyMeters;
}

class LocationResult {
  const LocationResult(this.outcome, this.fix);

  final LocationOutcome outcome;
  final LocationFix? fix;

  static const LocationResult denied = LocationResult(LocationOutcome.denied, null);
  static const LocationResult unavailable =
      LocationResult(LocationOutcome.unavailable, null);
  static const LocationResult unsupported =
      LocationResult(LocationOutcome.unsupported, null);
}

/// عقد الموقع: قناة واحدة اسمها `wateera/location`، نداء واحد اسمه `current`.
///
/// الطرف الأصلي بيرد بخريطة: `{status: "ok" | "denied" | "noFix", lat, lon, accuracy}`.
/// لو مفيش طرف أصلي (ديسكتوب/ويب/اختبار) بنرجع [LocationOutcome.unsupported]
/// بدل ما نرمي استثناء، فالإعدادات بتفضل شغالة بالاختيار اليدوي.
abstract class LocationService {
  Future<LocationResult> current();
}

class PlatformLocationService implements LocationService {
  PlatformLocationService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('wateera/location');

  final MethodChannel _channel;

  @override
  Future<LocationResult> current() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return LocationResult.unsupported;
    }
    try {
      final Map<String, dynamic>? reply =
          await _channel.invokeMapMethod<String, dynamic>('current');
      if (reply == null) return LocationResult.unavailable;
      final String? status = reply['status'] as String?;
      if (status == 'denied') return LocationResult.denied;
      final num? lat = reply['lat'] as num?;
      final num? lon = reply['lon'] as num?;
      if (status != 'ok' || lat == null || lon == null) {
        return LocationResult.unavailable;
      }
      return LocationResult(
        LocationOutcome.resolved,
        LocationFix(
          latitude: lat.toDouble(),
          longitude: lon.toDouble(),
          accuracyMeters: (reply['accuracy'] as num?)?.toDouble(),
        ),
      );
    } on MissingPluginException {
      return LocationResult.unsupported;
    } on PlatformException catch (error) {
      debugPrint('location: ${error.code}');
      return LocationResult.unavailable;
    }
  }
}
