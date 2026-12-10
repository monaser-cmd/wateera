import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/state/app_state.dart';

import 'app_state_test.dart' show FakeQuietMode;

MemoryStore storeWith(Map<String, dynamic> running) => MemoryStore(<String, String>{
      StoreKeys.settings: jsonEncode(<String, dynamic>{'onboardingDone': true, 'cityId': 'alexandria'}),
      StoreKeys.runningSession: jsonEncode(running),
    });

Map<String, dynamic> runningJson({required DateTime startedAt, required DateTime lastSeen}) => <String, dynamic>{
      'startedAt': startedAt.toIso8601String(),
      'endsAt': startedAt.add(const Duration(minutes: 25)).toIso8601String(),
      'plannedMinutes': 25,
      'remainingSeconds': 0,
      'lastSeenAt': lastSeen.toIso8601String(),
      'taskId': null,
      'phase': 'running',
      'stoppedByAdhan': false,
    };

Future<AppState> coldStart(MemoryStore store, DateTime now) async {
  final AppState app = AppState(store: store, clock: FixedClock(now), quietMode: FakeQuietMode(), autoTick: false);
  await app.init();
  return app;
}

void main() {
  test('جلسة شغالة لسه في وقتها بترجع شغالة بالوقت الباقي الحقيقي', () async {
    final DateTime start = DateTime.utc(2026, 12, 10, 7);
    final MemoryStore store = storeWith(runningJson(startedAt: start, lastSeen: start.add(const Duration(minutes: 5))));
    final AppState app = await coldStart(store, DateTime.utc(2026, 12, 10, 7, 10));

    expect(app.session.isActive, isTrue);
    expect(app.session.phase.name, 'running');
    expect(app.session.remainingSeconds, 15 * 60);
    expect(app.sessions, isEmpty);
    expect(await store.read(StoreKeys.runningSession), isNotNull);
  });

  test('جلسة خلص وقتها والتطبيق كان مقفول بتتسجل بالوقت اللي التطبيق كان شغال فيه بس، ومش مكتملة', () async {
    final DateTime start = DateTime.utc(2026, 12, 10, 7);
    final MemoryStore store = storeWith(runningJson(startedAt: start, lastSeen: start.add(const Duration(minutes: 5))));
    final AppState app = await coldStart(store, DateTime.utc(2026, 12, 10, 7, 40));

    expect(app.session.isActive, isFalse);
    expect(app.sessions, hasLength(1));
    expect(app.sessions.single.completed, isFalse);
    expect(app.sessions.single.actualSeconds, 5 * 60);
    expect(app.sessions.single.plannedMinutes, 25);
    expect((await store.read(StoreKeys.runningSession)) ?? '', isEmpty);
  });

  test('لو مفيش دليل إن التطبيق كان شغال بعد البداية، مفيش جلسة بتتسجل', () async {
    final DateTime start = DateTime.utc(2026, 12, 10, 7);
    final MemoryStore store = storeWith(runningJson(startedAt: start, lastSeen: start));
    final AppState app = await coldStart(store, DateTime.utc(2026, 12, 10, 7, 40));

    expect(app.session.isActive, isFalse);
    expect(app.sessions, isEmpty);
    expect((await store.read(StoreKeys.runningSession)) ?? '', isEmpty);
  });
}
