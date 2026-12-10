import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/app.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/data/cities.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/prayer_engine.dart';
import 'package:wateera/services/sensors.dart';
import 'package:wateera/state/app_state.dart';

import 'app_state_test.dart' show FakeQuietMode;

class FakeCompass implements CompassService {
  FakeCompass({this.status = CompassStatus.ready});

  final CompassStatus status;
  void Function(CompassReading)? onReading;
  bool stopped = false;

  @override
  Future<CompassStatus> start(
    void Function(CompassReading) handler, {
    double? latitude,
    double? longitude,
  }) async {
    onReading = handler;
    lastLatitude = latitude;
    lastLongitude = longitude;
    return status;
  }

  double? lastLatitude;
  double? lastLongitude;

  @override
  Future<void> stop() async {
    stopped = true;
  }

  void emit(double azimuth, {double tilt = 3, double declination = 0}) =>
      onReading?.call(CompassReading(
        azimuthDegrees: trueNorthAzimuth(magneticAzimuth: azimuth, declinationDegrees: declination),
        magneticAzimuthDegrees: azimuth,
        declinationDegrees: declination,
        tiltDegrees: tilt,
      ));
}

Future<AppState> pumpTimes(WidgetTester tester, CompassService compass) async {
  PrayerEngine.ensureTimezones();
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  tester.view.physicalSize = const Size(1170, 6000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final MemoryStore store = MemoryStore(<String, String>{
    'wateera.settings.v1': jsonEncode(
        const AppSettings(onboardingDone: true, cityId: 'alexandria').toJson()),
  });
  final AppState app = AppState(
    store: store,
    clock: FixedClock(DateTime.utc(2026, 12, 10, 7, 5)),
    quietMode: FakeQuietMode(),
    compass: compass,
    autoTick: false,
  );
  await app.init();
  await tester.pumpWidget(WateeraApp(store: store, appState: app));
  await tester.pumpAndSettle();
  return app;
}

void main() {
  test('زاوية الإبرة = زاوية القبلة ناقص سمت الجهاز', () {
    expect(qiblaBearing(qiblaDegrees: 136, deviceAzimuth: 90), closeTo(46, 0.01));
  });

  test('الزاوية بتلف صح لما تعدّي ٣٦٠', () {
    expect(qiblaBearing(qiblaDegrees: 10, deviceAzimuth: 350), closeTo(20, 0.01));
    expect(qiblaBearing(qiblaDegrees: 350, deviceAzimuth: 10), closeTo(340, 0.01));
  });

  test('الميل الزيادة بيتقال عليه قرّب الموبايل من الأفق', () {
    expect(isDeviceLevel(5), isTrue);
    expect(isDeviceLevel(40), isFalse);
  });

  testWidgets('البوصلة بتحرّك الإبرة مع سمت الجهاز', (WidgetTester tester) async {
    final FakeCompass compass = FakeCompass();
    await pumpTimes(tester, compass);

    await tester.tap(find.text('الفجر').first);
    await tester.pumpAndSettle();

    // مفيش قراءة لسه: القوس مش بيظهر قبل ما الحساس يبعت أول قراءة.
    expect(find.byKey(const Key('qibla-compass')), findsNothing);

    compass.emit(90);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('qibla-compass')), findsOneWidget);

    final Transform needle = tester.widget<Transform>(
      find.byKey(const Key('qibla-needle')),
    );
    // زاوية القبلة للإسكندرية ~136°، والجهاز على 90° ⇒ الإبرة على ~46°.
    final double expected = qiblaBearing(
      qiblaDegrees: PrayerEngine.qiblaDegrees(cityById('alexandria')),
      deviceAzimuth: 90,
    );
    expect(needle.transform.entry(0, 0), closeTo(_cos(expected), 0.01));
  });

  testWidgets('جهاز من غير بوصلة بيقول النص البديل والرقم بيفضل',
      (WidgetTester tester) async {
    final FakeCompass compass = FakeCompass(status: CompassStatus.unsupported);
    await pumpTimes(tester, compass);

    await tester.tap(find.text('الفجر').first);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('qibla-compass')), findsNothing);
    expect(find.textContaining('مفيش بوصلة'), findsOneWidget);
  });
}

double _cos(double degrees) => math.cos(degrees * 0.017453292519943295);
