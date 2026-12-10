import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// حفظ النسخة الاحتياطية على الجهاز: قناة wateera/backup.
///
/// الطرف الأصلي بيرد على:
///  - save → { filename, content } ويرجع مسار الملف (نص)
class BackupService {
  const BackupService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('wateera/backup');

  final MethodChannel _channel;

  bool get _supported {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid;
    } on Object {
      return false;
    }
  }

  /// بيرجع المسار اللي الملف اتحفظ فيه، أو null لو الحفظ مش متاح.
  Future<String?> save({required String filename, required String content}) async {
    if (!_supported) return null;
    try {
      return await _channel.invokeMethod<String>('save', <String, Object>{
        'filename': filename,
        'content': content,
      });
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
