import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// ويدجت الشاشة الرئيسية: قناة wateera/widget.
///
/// الطرف الأصلي (أندرويد) بيرد على:
///  - update → { prayer, time, remaining, remainingMs, sessions } ويرجع bool
///
/// [remainingMs] هو الباقي على الصلاة بالمللي ثانية، والطرف الأصلي بيستخدمه
/// في Chronometer بيعد بنفسه — عشان العدّاد ميتجمّدش لما التطبيق يقفل.
///
/// لو القناة مش موجودة بترجع بهدوء، والتطبيق بيكمل عادي.
class HomeWidgetService {
  const HomeWidgetService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('wateera/widget');

  final MethodChannel _channel;

  bool get _supported {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid;
    } on Object {
      return false;
    }
  }

  Future<void> update({
    required String prayer,
    required String time,
    required String remaining,
    required int remainingMs,
    required String sessions,
  }) async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<bool>('update', <String, Object>{
        'prayer': prayer,
        'time': time,
        'remaining': remaining,
        'remainingMs': remainingMs,
        'sessions': sessions,
      });
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}
