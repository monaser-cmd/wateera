import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/core/format.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/prayer_engine.dart';
import 'package:wateera/state/app_state.dart';

import 'app_state_test.dart' show FakeQuietMode;

/// يومين قبل «النهارده» في نفس المدينة.
String _dayBefore(int days) {
  final DateTime now = DateTime.utc(2026, 12, 10, 7, 5);
  return dayKey(now.subtract(Duration(days: days)));
}

Future<AppState> bootTasks(List<DayTask> tasks, {Map<String, String> extra = const <String, String>{}}) async {
  PrayerEngine.ensureTimezones();
  final MemoryStore store = MemoryStore(<String, String>{
    'wateera.settings.v1': jsonEncode(
        const AppSettings(onboardingDone: true, cityId: 'alexandria').toJson()),
    'wateera.tasks.v1': jsonEncode(tasks.map((DayTask t) => t.toJson()).toList()),
    ...extra,
  });
  final AppState app = AppState(
    store: store,
    clock: FixedClock(DateTime.utc(2026, 12, 10, 7, 5)),
    quietMode: FakeQuietMode(),
    autoTick: false,
  );
  await app.init();
  return app;
}

void main() {
  test('المهمة اللي ما خلصتش بتترحّل لليوم، واللي خلصت بتفضل مكانها', () async {
    final String yesterday = _dayBefore(1);
    final AppState app = await bootTasks(<DayTask>[
      DayTask(id: 'a', day: yesterday, title: 'مراجعة', segment: PrayerKey.asr),
      DayTask(id: 'b', day: yesterday, title: 'خلصت', segment: PrayerKey.asr, done: true),
    ]);

    final List<DayTask> today = app.tasksForSegment(PrayerKey.asr);
    expect(today.map((DayTask t) => t.id), contains('a'));
    expect(today.map((DayTask t) => t.id), isNot(contains('b')));
    expect(today.firstWhere((DayTask t) => t.id == 'a').title, 'مراجعة');
  });

  test('الترحيل بيتحفظ في التخزين مش بس في الذاكرة', () async {
    final String yesterday = _dayBefore(1);
    final MemoryStore store = MemoryStore(<String, String>{
      'wateera.settings.v1': jsonEncode(
          const AppSettings(onboardingDone: true, cityId: 'alexandria').toJson()),
      'wateera.tasks.v1': jsonEncode(<Map<String, dynamic>>[
        DayTask(id: 'a', day: yesterday, title: 'مراجعة', segment: PrayerKey.asr).toJson(),
      ]),
    });
    PrayerEngine.ensureTimezones();
    final AppState app = AppState(
      store: store,
      clock: FixedClock(DateTime.utc(2026, 12, 10, 7, 5)),
      quietMode: FakeQuietMode(),
      autoTick: false,
    );
    await app.init();

    final String? raw = await store.read('wateera.tasks.v1');
    final List<dynamic> decoded = jsonDecode(raw!) as List<dynamic>;
    final Map<String, dynamic> saved = decoded.first as Map<String, dynamic>;
    expect(saved['day'], dayKey(DateTime.utc(2026, 12, 10, 7, 5)));
  });

  test('المهمة اللي لسه قدّامها يوم ما بتتحركش', () async {
    final String tomorrow = dayKey(DateTime.utc(2026, 12, 11, 7, 5));
    final AppState app = await bootTasks(<DayTask>[
      DayTask(id: 'later', day: tomorrow, title: 'بكرة', segment: PrayerKey.maghrib),
    ]);

    expect(app.tasksForSegment(PrayerKey.maghrib), isEmpty);
    expect(app.tasksForSegment(PrayerKey.maghrib, day: tomorrow).length, 1);
  });

  test('المهام اللي خلصت من أيام فاتت ما بتترجّعش', () async {
    final AppState app = await bootTasks(<DayTask>[
      DayTask(id: 'x', day: _dayBefore(3), title: 'قديم', segment: PrayerKey.fajr, done: true),
      DayTask(id: 'y', day: _dayBefore(3), title: 'قديم مفتوح', segment: PrayerKey.fajr),
    ]);

    final List<DayTask> today = app.tasksForSegment(PrayerKey.fajr);
    expect(today.map((DayTask t) => t.id), <String>['y']);
  });
}
