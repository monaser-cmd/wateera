import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/data/cities.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/prayer_engine.dart';
import 'package:wateera/state/app_state.dart';

import 'app_state_test.dart' show FakeQuietMode;

void main() {
  test('المواقيت مرتبة وجوه نفس اليوم المحلي في أسبوع تغيير التوقيت', () {
    final City cairo = cityById('cairo');
    const AppSettings settings = AppSettings(onboardingDone: true, cityId: 'cairo');
    for (int day = 28; day <= 31; day++) {
      final DateTime now = DateTime.utc(2026, 10, day, 9);
      final DayPlan plan = PrayerEngine.planFor(city: cairo, settings: settings, now: now);
      DateTime? previous;
      for (final MapEntry<PrayerKey, DateTime> entry in plan.today.entries) {
        if (previous != null) {
          expect(entry.value.isAfter(previous), isTrue,
              reason: '${entry.key} مش بعد اللي قبله في $day');
        }
        previous = entry.value;
      }
      final DateTime first = plan.today.entries.first.value;
      final DateTime last = plan.today.entries.last.value;
      expect(last.difference(first).inHours, lessThan(24));
    }
  });

  test('جلسة بتعدي نص الليل بتتسجل مرة واحدة وبمدة صحيحة', () async {
    final FixedClock clock = FixedClock(DateTime.utc(2026, 12, 10, 21, 50)); // 23:50 القاهرة
    final AppState app = AppState(
      store: MemoryStore(<String, String>{}),
      clock: clock,
      quietMode: FakeQuietMode(),
      autoTick: false,
    );
    await app.init();
    app.session.start(25);
    clock.value = DateTime.utc(2026, 12, 10, 22, 20); // 00:20 القاهرة
    app.session.tick();
    app.session.tick();

    expect(app.sessions, hasLength(1));
    expect(app.sessions.single.completed, isTrue);
    expect(app.sessions.single.plannedMinutes, 25);
    expect(app.sessions.single.actualSeconds, 25 * 60);
  });

  test('لقطة جلسة تالفة مش بتكسر فتح التطبيق وبتتمسح', () async {
    final MemoryStore store = MemoryStore(<String, String>{
      StoreKeys.runningSession: '{"startedAt": "مش تاريخ", "plannedMinutes": 25}',
    });
    final AppState app = AppState(
      store: store,
      clock: FixedClock(DateTime.utc(2026, 12, 10, 9)),
      quietMode: FakeQuietMode(),
      autoTick: false,
    );
    await app.init();
    expect(app.session.isActive, isFalse);
    expect(app.sessions, isEmpty);
    expect((await store.read(StoreKeys.runningSession)) ?? '', isEmpty);
  });
}
