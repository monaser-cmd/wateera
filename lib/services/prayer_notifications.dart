import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum NotificationStatus {
  /// المنصة مفيهاش إشعارات مجدولة في النسخة دي (ويب مثلًا).
  unsupported,

  /// المستخدم مانع الإشعارات.
  denied,

  /// مسموح.
  granted,
}

/// منبه واحد: وقت مطلق + النص اللي هيظهر.
class PrayerAlarmItem {
  const PrayerAlarmItem({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
  });

  final int id;
  final DateTime at;
  final String title;
  final String body;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'at': at.millisecondsSinceEpoch,
        'title': title,
        'body': body,
      };
}

/// عقد الإشعارات: قناة واحدة اسمها wateera/notify.
///
/// الطرف الأصلي (أندرويد) بيرد على:
///  - status            → "granted" | "denied"
///  - requestPermission → يطلب إذن الإشعارات، ويرجع bool
///  - schedule          → (items: قائمة منبهات) ويرجع عدد اللي اتضبط
///  - cancelAll         → يلغي كل المنبهات
///
/// لو القناة مش موجودة (تست أو ويب أو منصة تانية) بترجع unsupported
/// من غير ما ترمي خطأ، والتطبيق بيكمل عادي.
abstract class PrayerNotificationService {
  Future<NotificationStatus> status();
  Future<bool> requestPermission();
  Future<int> schedule(List<PrayerAlarmItem> items);
  Future<void> cancelAll();

  /// إشعار دائم صامت بالصلاة الجاية. [atMs] هو وقت الصلاة نفسه،
  /// والطرف الأصلي بيستخدمه كعدّاد بيتحرك من النظام.
  Future<void> ticker({
    required String title,
    required int atMs,
    required bool enabled,
  }) async {}
}

class PlatformPrayerNotificationService implements PrayerNotificationService {
  PlatformPrayerNotificationService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('wateera/notify');

  final MethodChannel _channel;

  bool get _supported {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid;
    } on Object {
      return false;
    }
  }

  @override
  Future<NotificationStatus> status() async {
    if (!_supported) return NotificationStatus.unsupported;
    try {
      final String? raw = await _channel.invokeMethod<String>('status');
      if (raw == 'granted') return NotificationStatus.granted;
      if (raw == 'denied') return NotificationStatus.denied;
      return NotificationStatus.unsupported;
    } on MissingPluginException {
      return NotificationStatus.unsupported;
    } on PlatformException {
      return NotificationStatus.unsupported;
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_supported) return false;
    try {
      final bool? granted = await _channel.invokeMethod<bool>('requestPermission');
      return granted ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<int> schedule(List<PrayerAlarmItem> items) async {
    if (!_supported || items.isEmpty) return 0;
    try {
      final int? count = await _channel.invokeMethod<int>(
        'schedule',
        <String, Object>{
          'items': items.map((PrayerAlarmItem item) => item.toJson()).toList(),
        },
      );
      return count ?? 0;
    } on MissingPluginException {
      return 0;
    } on PlatformException {
      return 0;
    }
  }

  @override
  Future<void> ticker({
    required String title,
    required int atMs,
    required bool enabled,
  }) async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('ticker', <String, Object>{
        'title': title,
        'atMs': atMs,
        'enabled': enabled,
      });
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('cancelAll');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}
