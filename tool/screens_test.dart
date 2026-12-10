// لقطات شاشة للتحقق البصري. مش جزء من الـCI:
//   flutter test tool/screens_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/app.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/core/l10n.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/prayer_engine.dart';
import 'package:wateera/services/sensors.dart';
import 'package:wateera/state/app_state.dart';

import '../test/app_state_test.dart' show FakeQuietMode;

const String outDir = '/tmp/shots';
final GlobalKey shotKey = GlobalKey();

Future<void> loadFont(String family, List<String> paths) async {
  final FontLoader loader = FontLoader(family);
  for (final String path in paths) {
    final Uint8List bytes = File(path).readAsBytesSync();
    loader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

Future<AppState> boot(
  WidgetTester tester, {
  required AppSettings settings,
  List<FocusSession> sessions = const <FocusSession>[],
  Size size = const Size(390, 844),
  CompassService? compass,
}) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  tester.view.physicalSize = Size(size.width * 3, size.height * 3);
  tester.view.devicePixelRatio = 3;
  final MemoryStore store = MemoryStore(<String, String>{
    'wateera.settings.v1': jsonEncode(settings.toJson()),
    if (sessions.isNotEmpty)
      'wateera.sessions.v1': jsonEncode(sessions.map((FocusSession s) => s.toJson()).toList()),
  });
  final AppState app = AppState(
    store: store,
    clock: FixedClock(DateTime.utc(2026, 12, 10, 7, 5)),
    quietMode: FakeQuietMode(),
    compass: compass,
    autoTick: false,
  );
  await app.init();
  await tester.pumpWidget(
    RepaintBoundary(key: shotKey, child: WateeraApp(store: store, appState: app)),
  );
  await tester.pumpAndSettle();
  return app;
}

Future<void> shoot(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  final RenderRepaintBoundary boundary =
      shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final ByteData? bytes = await tester.runAsync<ByteData?>(() async {
    final ui.Image image = await boundary.toImage(pixelRatio: 2);
    return image.toByteData(format: ui.ImageByteFormat.png);
  });
  Directory(outDir).createSync(recursive: true);
  File('$outDir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
}

class FakeCompassShot implements CompassService {
  void Function(CompassReading)? _handler;

  @override
  Future<CompassStatus> start(
    void Function(CompassReading reading) onReading, {
    double? latitude,
    double? longitude,
  }) async {
    _handler = onReading;
    return CompassStatus.ready;
  }

  @override
  Future<void> stop() async {
    _handler = null;
  }

  void emit(double azimuth) => _handler?.call(CompassReading(azimuthDegrees: azimuth, tiltDegrees: 4));
}

void main() {
  setUpAll(() async {
    PrayerEngine.ensureTimezones();
    await loadFont('IBMPlexSansArabic', <String>[
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await loadFont('NotoKufiArabic', <String>['assets/fonts/NotoKufiArabic-VF.ttf']);
    await loadFont('Inter', <String>['assets/fonts/Inter-VF.ttf']);
    final String icons = '/home/sandbox/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
    if (File(icons).existsSync()) {
      await loadFont('MaterialIcons', <String>[icons]);
    }
  });

  testWidgets('onboarding', (WidgetTester tester) async {
    await boot(tester, settings: const AppSettings());
    await shoot(tester, '01_onboarding');
  });

  testWidgets('today', (WidgetTester tester) async {
    await boot(tester, settings: const AppSettings(onboardingDone: true));
    await shoot(tester, '02_today');
  });

  testWidgets('session', (WidgetTester tester) async {
    final AppState app = await boot(tester, settings: const AppSettings(onboardingDone: true));
    app.session.start(45);
    await tester.pumpAndSettle();
    // الجلسة شغالة أصلاً، فالكارت بيرجّعها بدل ما يبدأ واحدة جديدة.
    await tester.tap(find.text('جلسة شغالة'));
    await tester.pumpAndSettle();
    await shoot(tester, '03_session');
  });

  testWidgets('prayer break', (WidgetTester tester) async {
    final AppState app = await boot(tester, settings: const AppSettings(onboardingDone: true));
    app.session.start(45);
    await tester.pumpAndSettle();
    // الجلسة شغالة أصلاً، فالكارت بيرجّعها بدل ما يبدأ واحدة جديدة.
    await tester.tap(find.text('جلسة شغالة'));
    await tester.pumpAndSettle();
    app.session.onPrayerArrival(PrayerKey.dhuhr);
    await shoot(tester, '04_prayer_break');
  });

  testWidgets('log', (WidgetTester tester) async {
    final DateTime now = DateTime.utc(2026, 12, 10, 7, 5);
    final List<FocusSession> sessions = <FocusSession>[
      for (final int day in <int>[1, 2, 3, 6, 7, 8, 9, 10])
        FocusSession(
          id: 's$day',
          startedAt: DateTime(2026, 12, day, 9),
          endedAt: DateTime(2026, 12, day, 9, 25),
          plannedMinutes: 25,
          actualSeconds: 1500,
          completed: true,
        ),
      FocusSession(
        id: 's10b',
        startedAt: DateTime(2026, 12, 10, 14),
        endedAt: DateTime(2026, 12, 10, 14, 45),
        plannedMinutes: 45,
        actualSeconds: 2700,
        completed: true,
      ),
    ];
    await boot(tester, settings: const AppSettings(onboardingDone: true), sessions: sessions);
    await tester.tap(find.text('الإحصائيات').last);
    await shoot(tester, '05_log');
    expect(now.year, 2026);
  });

  testWidgets('prayer times', (WidgetTester tester) async {
    await boot(tester, settings: const AppSettings(onboardingDone: true));
    await tester.tap(find.text('الفجر').first);
    await shoot(tester, '06_times');
  });

  testWidgets('settings', (WidgetTester tester) async {
    await boot(
      tester,
      settings: const AppSettings(
        onboardingDone: true,
        prayerNotifications: true,
        quietModeEnabled: true,
      ),
    );
    await tester.tap(find.text('الإعدادات').last);
    for (int i = 0; i < 3; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    await shoot(tester, '07_settings');
  });

  testWidgets('today big text', (WidgetTester tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await boot(tester, settings: const AppSettings(onboardingDone: true));
    await shoot(tester, '17_today_big_text');
  });

  testWidgets('session task', (WidgetTester tester) async {
    final AppState app = await boot(tester, settings: const AppSettings(onboardingDone: true));
    await app.addTask('مراجعة الفصل التالت', app.plan.activeSegment.start);
    await tester.pumpAndSettle();
    final String id = app.tasksForSegment(app.plan.activeSegment.start).single.id;
    await tester.scrollUntilVisible(find.byKey(Key('task-focus-$id')), 300);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('task-focus-$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('25').first);
    await tester.pumpAndSettle();
    await shoot(tester, '16_session_task');
  });

  testWidgets('settings short', (WidgetTester tester) async {
    await boot(tester, settings: const AppSettings(onboardingDone: true));
    await tester.tap(find.text('الإعدادات').last);
    await shoot(tester, '18_settings_short');
  });

  testWidgets('prayer settings', (WidgetTester tester) async {
    await boot(tester, settings: const AppSettings(onboardingDone: true, prayerNotifications: true));
    await tester.tap(find.text('الإعدادات').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('تفاصيل المواقيت').last);
    await shoot(tester, '19_prayer_settings');
  });

  testWidgets('onboarding notifications', (WidgetTester tester) async {
    await boot(tester, settings: const AppSettings());
    for (int i = 0; i < 3; i++) {
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
    }
    await shoot(tester, '20_onboarding_notifications');
  });

  testWidgets('qibla', (WidgetTester tester) async {
    final FakeCompassShot compass = FakeCompassShot();
    await boot(
      tester,
      settings: const AppSettings(onboardingDone: true),
      compass: compass,
      size: const Size(390, 1180),
    );
    await tester.tap(find.text('الفجر').first);
    await tester.pumpAndSettle();
    compass.emit(90);
    await tester.pumpAndSettle();
    await shoot(tester, '15_qibla');
  });

  testWidgets('settings location', (WidgetTester tester) async {
    await boot(tester, settings: const AppSettings(onboardingDone: true));
    await tester.tap(find.text('الإعدادات').last);
    await shoot(tester, '14_settings_location');
  });

  testWidgets('settings ticker', (WidgetTester tester) async {
    await boot(
      tester,
      settings: const AppSettings(
        onboardingDone: true,
        prayerNotifications: true,
        nextPrayerTicker: true,
      ),
    );
    await tester.tap(find.text('الإعدادات').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('تفاصيل المواقيت').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('الصلاة الجاية على شاشة القفل'), 300);
    await tester.pumpAndSettle();
    await shoot(tester, '13_settings_ticker');
  });

  testWidgets('blocked apps with status bar', (WidgetTester tester) async {
    await boot(tester, settings: const AppSettings(onboardingDone: true));
    // شريط حالة ٤٤ نقطة منطقية: المحتوى لازم يبدأ تحته.
    tester.view.padding = const FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
    tester.view.viewPadding = const FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await tester.pumpAndSettle();
    final String navApps = StringsScope.of(tester.element(find.byType(Scaffold).first)).navApps;
    await tester.tap(find.text(navApps));
    await tester.pumpAndSettle();
    await shoot(tester, '21_apps_status_bar');
  });

  testWidgets('blocked apps', (WidgetTester tester) async {
    await boot(tester, settings: const AppSettings(onboardingDone: true, quietModeEnabled: true));
    await tester.tap(find.text('التطبيقات').last);
    await tester.pumpAndSettle();
    await shoot(tester, '09_blocked_apps');
  });

  testWidgets('backup', (WidgetTester tester) async {
    await boot(tester, settings: const AppSettings(onboardingDone: true));
    await tester.tap(find.text('الإعدادات').last);
    await tester.pumpAndSettle();
    for (int i = 0; i < 6; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('نسخة احتياطية'));
    await tester.pumpAndSettle();
    await shoot(tester, '11_backup');
  });

  testWidgets('today with a running session', (WidgetTester tester) async {
    final AppState app = await boot(tester, settings: const AppSettings(onboardingDone: true));
    app.session.start(45);
    await tester.pumpAndSettle();
    await shoot(tester, '12_today_running');
  });

  testWidgets('english today', (WidgetTester tester) async {
    await boot(tester, settings: const AppSettings(onboardingDone: true, arabic: false));
    await shoot(tester, '09_today_en');
  });
}
