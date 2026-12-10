import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/prayer_engine.dart';
import 'package:wateera/state/app_state.dart';

import 'app_state_test.dart' show FakeQuietMode;

Future<AppState> _boot(AppSettings settings) async {
  final MemoryStore store = MemoryStore(<String, String>{
    'wateera.settings.v1': jsonEncode(settings.toJson()),
  });
  final AppState app = AppState(
    store: store,
    clock: FixedClock(DateTime.utc(2026, 12, 10, 9)),
    quietMode: FakeQuietMode(),
    autoTick: false,
  );
  await app.init();
  return app;
}

void main() {
  setUpAll(PrayerEngine.ensureTimezones);

  test('وضع السفر بيغيّر المدينة لحد التاريخ', () async {
    final AppState app = await _boot(const AppSettings(
      onboardingDone: true,
      cityId: 'alexandria',
      travelCityId: 'cairo',
      travelUntil: '2026-12-12',
    ));

    expect(app.isTravelling, isTrue);
    expect(app.city.id, 'cairo');

    await app.endTravel();
    expect(app.isTravelling, isFalse);
    expect(app.city.id, 'alexandria');
  });

  test('السفر المنتهي بيرجع المدينة الأساسية', () async {
    final AppState app = await _boot(const AppSettings(
      onboardingDone: true,
      cityId: 'alexandria',
      travelCityId: 'cairo',
      travelUntil: '2026-12-01',
    ));

    expect(app.isTravelling, isFalse);
    expect(app.city.id, 'alexandria');
  });

  test('النسخة الاحتياطية بتتصدّر وبتترجع', () async {
    final AppState app = await _boot(const AppSettings(onboardingDone: true));
    await app.addSession(FocusSession(
      id: 's1',
      startedAt: DateTime(2026, 12, 10, 8),
      endedAt: DateTime(2026, 12, 10, 8, 25),
      plannedMinutes: 25,
      actualSeconds: 1500,
      completed: true,
      stoppedByAdhan: false,
    ));
    await app.addTask('مراجعة', PrayerKey.asr);

    final String exported = app.exportBackup();
    expect(exported.contains('s1'), isTrue);

    final AppState fresh = await _boot(const AppSettings(onboardingDone: true));
    final int restored = await fresh.importBackup(exported);
    expect(restored, greaterThanOrEqualTo(2));
    expect(fresh.sessions.length, 1);
    expect(fresh.tasksForSegment(PrayerKey.asr).length, 1);
  });

  test('نسخة غلط بترفض بهدوء', () async {
    final AppState app = await _boot(const AppSettings(onboardingDone: true));
    expect(() => app.importBackup('مش نسخة'), throwsA(isA<FormatException>()));
  });
}
