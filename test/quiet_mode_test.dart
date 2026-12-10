import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/quiet_mode.dart';
import 'package:wateera/state/app_state.dart';

import 'app_state_test.dart' show FakeQuietMode;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('إشارة إنهاء الهدوء من أندرويد بتوصل للمستمع في Dart', () async {
    final PlatformQuietModeService service = PlatformQuietModeService(
      channel: const MethodChannel('wateera/quiet'),
    );
    int ended = 0;
    service.attachEndHandler(() => ended++);

    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      'wateera/quiet',
      const StandardMethodCodec().encodeMethodCall(const MethodCall('onEndRequested')),
      (ByteData? _) {},
    );

    expect(ended, 1);
  });

  test('إنهاء الهدوء من الشاشة الأصلية بيقفل الجلسة ويرجّع حالة الهدوء', () async {
    final FakeQuietMode quiet = FakeQuietMode()..statusValue = QuietStatus.ready;
    final AppState app = AppState(
      store: MemoryStore(<String, String>{
        'wateera.settings.v1': jsonEncode(const AppSettings(onboardingDone: true).toJson()),
      }),
      clock: FixedClock(DateTime.utc(2026, 12, 10, 7)),
      quietMode: quiet,
      autoTick: false,
    );
    await app.init();

    await app.startQuiet(<String>['com.example.one']);
    expect(quiet.statusValue, QuietStatus.active);
    app.session.start(25);
    expect(app.session.isActive, isTrue);

    quiet.endFromNative();
    await Future<void>.delayed(Duration.zero);

    expect(app.session.isActive, isFalse);
    expect(quiet.statusValue, isNot(QuietStatus.active));
  });
}
