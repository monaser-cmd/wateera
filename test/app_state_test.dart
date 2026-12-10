import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/core/format.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/prayer_engine.dart';
import 'package:wateera/services/quiet_mode.dart';
import 'package:wateera/state/app_state.dart';
import 'package:wateera/data/blocked_apps.dart';

class FakeQuietMode implements QuietModeService {
  QuietStatus statusValue = QuietStatus.unsupported;

  @override
  Future<QuietModeState> status() async => QuietModeState(statusValue);

  @override
  Future<bool> requestAccess() async {
    statusValue = QuietStatus.ready;
    return true;
  }

  @override
  Future<bool> start(List<String> packages) async {
    if (statusValue == QuietStatus.unsupported) return false;
    statusValue = QuietStatus.active;
    return true;
  }

  @override
  Future<void> stop() async {
    if (statusValue == QuietStatus.active) statusValue = QuietStatus.ready;
  }
  void Function()? _endHandler;

  @override
  void attachEndHandler(void Function() handler) {
    _endHandler = handler;
  }

  /// محاكاة ضغط «إنهاء الهدوء» من الشاشة اللي فوق التطبيق (الطبقة الأصلية).
  void endFromNative() {
    _endHandler?.call();
  }

  @override
  Future<List<InstalledApp>> listApps() async => const <InstalledApp>[
        InstalledApp(packageName: 'com.example.one', label: 'تطبيق تجريبي'),
        InstalledApp(packageName: 'com.example.two', label: 'Sample app'),
      ];

}

FocusSession sessionOn(DateTime day, {bool completed = true}) => FocusSession(
      id: 'session-${day.millisecondsSinceEpoch}',
      startedAt: DateTime(day.year, day.month, day.day, 10),
      endedAt: DateTime(day.year, day.month, day.day, 10, 25),
      plannedMinutes: 25,
      actualSeconds: 1500,
      completed: completed,
    );

void main() {
  setUpAll(PrayerEngine.ensureTimezones);

  test('أول تشغيل: إعدادات افتراضية بدون أي بيانات', () async {
    final AppState app = AppState(
      store: MemoryStore(),
      clock: FixedClock(DateTime.utc(2026, 12, 10, 7)),
      quietMode: FakeQuietMode(),
      autoTick: false,
    );
    await app.init();

    expect(app.ready, isTrue);
    expect(app.settings.onboardingDone, isFalse);
    expect(app.settings.cityId, 'alexandria');
    expect(app.sessions, isEmpty);
    expect(app.quietState.status, QuietStatus.unsupported);
    app.dispose();
  });

  test('الإعدادات والجلسات بتفضل محفوظة بعد إعادة التشغيل', () async {
    final MemoryStore store = MemoryStore();
    final AppState first = AppState(
      store: store,
      clock: FixedClock(DateTime.utc(2026, 12, 10, 7)),
      quietMode: FakeQuietMode(),
      autoTick: false,
    );
    await first.init();
    await first.patchSettings((AppSettings s) =>
        s.copyWith(arabic: false, cityId: 'riyadh', plusUnlocked: true, onboardingDone: true));
    await first.addSession(sessionOn(first.cityDate));
    first.dispose();

    final AppState second = AppState(
      store: store,
      clock: FixedClock(DateTime.utc(2026, 12, 10, 7)),
      quietMode: FakeQuietMode(),
      autoTick: false,
    );
    await second.init();

    expect(second.settings.arabic, isFalse);
    expect(second.settings.cityId, 'riyadh');
    expect(second.settings.plusUnlocked, isTrue);
    expect(second.sessions.length, 1);
    expect(second.sessions.first.completed, isTrue);
    second.dispose();
  });

  test('مفيش حد مصطنع على عدد الجلسات من غير دفع حقيقي', () async {
    final AppState app = AppState(
      store: MemoryStore(),
      clock: FixedClock(DateTime.utc(2026, 12, 10, 7)),
      quietMode: FakeQuietMode(),
      autoTick: false,
    );
    await app.init();
    expect(app.canStartSession, isTrue);

    await app.addSession(sessionOn(app.cityDate));
    expect(app.canStartSession, isTrue);
  });

  test('المهام بتتضاف وتتقفل وتتحذف', () async {
    final AppState app = AppState(
      store: MemoryStore(),
      clock: FixedClock(DateTime.utc(2026, 12, 10, 7)),
      quietMode: FakeQuietMode(),
      autoTick: false,
    );
    await app.init();

    await app.addTask('مراجعة الفصل التاني', PrayerKey.asr);
    expect(app.tasksForSegment(PrayerKey.asr).length, 1);
    final DayTask task = app.tasksForSegment(PrayerKey.asr).first;
    expect(task.done, isFalse);

    await app.toggleTask(task.id);
    expect(app.tasksForSegment(PrayerKey.asr).first.done, isTrue);

    await app.deleteTask(task.id);
    expect(app.tasksForSegment(PrayerKey.asr), isEmpty);
    app.dispose();
  });

  test('سجل الشهر بيجمع الجلسات المكتملة بس', () async {
    final AppState app = AppState(
      store: MemoryStore(),
      clock: FixedClock(DateTime.utc(2026, 12, 10, 7)),
      quietMode: FakeQuietMode(),
      autoTick: false,
    );
    await app.init();
    final DateTime day = app.cityDate;
    await app.addSession(sessionOn(day));
    await app.addSession(sessionOn(day, completed: false));

    expect(app.sessionsInMonth(day.year, day.month), 1);
    expect(app.minutesInMonth(day.year, day.month), 25);
    final Map<String, int> activity = app.monthActivity(day.year, day.month);
    expect(activity[dayKey(day)], 1);
    app.dispose();
  });

  test('الهدوء بيتقرا من الطبقة الأصلية وبيرجع unsupported بهدوء', () async {
    final FakeQuietMode quiet = FakeQuietMode();
    final AppState app = AppState(
      store: MemoryStore(),
      clock: FixedClock(DateTime.utc(2026, 12, 10, 7)),
      quietMode: quiet,
      autoTick: false,
    );
    await app.init();
    expect(app.quietState.status, QuietStatus.unsupported);
    expect(await app.startQuiet(const <String>[]), isFalse);
    expect(await app.requestQuietAccess(), isTrue);
    expect(await app.startQuiet(const <String>['com.example.app']), isTrue);
    expect(app.quietState.status, QuietStatus.active);
    await app.stopQuiet();
    expect(app.quietState.status, QuietStatus.ready);
    app.dispose();
  });

  test('إعدادات JSON بترجع زي ما دخلت', () {
    const AppSettings settings = AppSettings(
      cityId: 'dubai',
      method: CalcMethod.dubai,
      hanafiAsr: true,
      adjustments: <String, int>{'fajr': 3, 'isha': -2},
      durations: <int>[30, 60],
      defaultDuration: 30,
      easternDigits: true,
      plusUnlocked: true,
    );
    final AppSettings decoded =
        AppSettings.fromJson(jsonDecode(jsonEncode(settings.toJson())) as Map<String, dynamic>);

    expect(decoded.cityId, 'dubai');
    expect(decoded.method, CalcMethod.dubai);
    expect(decoded.hanafiAsr, isTrue);
    expect(decoded.adjustmentFor(PrayerKey.fajr), 3);
    expect(decoded.adjustmentFor(PrayerKey.isha), -2);
    expect(decoded.durations, <int>[30, 60]);
    expect(decoded.easternDigits, isTrue);
    expect(decoded.plusUnlocked, isTrue);
  });
}
