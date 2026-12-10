import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/blocked_apps.dart';

enum QuietStatus {
  /// الجهاز/المنصة مفيهاش دعم لقفل التطبيقات في النسخة دي.
  unsupported,

  /// محتاج إذن المستخدم (الوصول للاستخدام).
  needsAccess,

  /// جاهز.
  ready,

  /// شغّال دلوقتي.
  active,
}

class QuietModeState {
  const QuietModeState(this.status, {this.blockedCount = 0, this.message});

  final QuietStatus status;
  final int blockedCount;
  final String? message;
}

/// عقد الهدوء: الواجهة بتتكلم مع الطبقة الأصلية عبر قناة واحدة اسمها wateera/quiet.
///
/// الطرف الأصلي (أندرويد) لازم يرد على:
///  - status        → "ready" | "needsAccess" | "active"
///  - requestAccess → يفتح إعدادات الوصول للاستخدام، ويرجع bool
///  - start         → (blockedPackages: قائمة باكدجات) يبدأ القفل، ويرجع bool
///  - stop          → يوقف القفل
///
/// لحد ما الطرف الأصلي يتكتب، التطبيق بيشتغل عادي وبيرجع [QuietStatus.unsupported]
/// بدل ما يرمي خطأ — الهدوء بيبقى مقفول، والباقي شغّال.
abstract class QuietModeService {
  Future<QuietModeState> status();
  Future<bool> requestAccess();
  Future<bool> start(List<String> packages);
  Future<void> stop();

  /// الطرف الأصلي بينده الدالة دي لو المستخدم أنهى الهدوء من الشاشة اللي فوق التطبيق.
  void attachEndHandler(void Function() handler) {}

  /// التطبيقات اللي ليها أيقونة في اللانشر. بترجع فاضية لو المنصة مش مدعومة.
  Future<List<InstalledApp>> listApps() async => const <InstalledApp>[];
}

class PlatformQuietModeService implements QuietModeService {
  PlatformQuietModeService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('wateera/quiet') {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  final MethodChannel _channel;
  void Function()? _onEndRequested;

  Future<Object?> _handleNativeCall(MethodCall call) async {
    if (call.method == 'onEndRequested') {
      _onEndRequested?.call();
    }
    return null;
  }

  @override
  void attachEndHandler(void Function() handler) {
    _onEndRequested = handler;
  }

  @override
  Future<List<InstalledApp>> listApps() async {
    if (!_supported) return const <InstalledApp>[];
    try {
      final List<Object?>? raw = await _channel.invokeMethod<List<Object?>>('listApps');
      if (raw == null) return const <InstalledApp>[];
      final List<InstalledApp> apps = <InstalledApp>[];
      for (final Object? item in raw) {
        if (item is Map) {
          final Object? packageName = item['package'];
          final Object? label = item['label'];
          if (packageName is String && packageName.isNotEmpty) {
            apps.add(InstalledApp(
              packageName: packageName,
              label: label is String && label.isNotEmpty ? label : packageName,
            ));
          }
        }
      }
      return apps;
    } on MissingPluginException {
      return const <InstalledApp>[];
    } on PlatformException {
      return const <InstalledApp>[];
    }
  }

  bool get _supported {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid;
    } on Object {
      return false;
    }
  }

  @override
  Future<QuietModeState> status() async {
    if (!_supported) {
      return const QuietModeState(QuietStatus.unsupported);
    }
    try {
      final String? raw = await _channel.invokeMethod<String>('status');
      switch (raw) {
        case 'ready':
          return const QuietModeState(QuietStatus.ready);
        case 'active':
          return const QuietModeState(QuietStatus.active);
        case 'needsAccess':
          return const QuietModeState(QuietStatus.needsAccess);
        default:
          return const QuietModeState(QuietStatus.unsupported);
      }
    } on MissingPluginException {
      return const QuietModeState(QuietStatus.unsupported);
    } on PlatformException catch (error) {
      return QuietModeState(QuietStatus.unsupported, message: error.message);
    }
  }

  @override
  Future<bool> requestAccess() async {
    if (!_supported) return false;
    try {
      final bool? granted = await _channel.invokeMethod<bool>('requestAccess');
      return granted ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> start(List<String> packages) async {
    if (!_supported) return false;
    try {
      final bool? started = await _channel.invokeMethod<bool>(
        'start',
        <String, Object>{'blockedPackages': packages},
      );
      return started ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> stop() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}
