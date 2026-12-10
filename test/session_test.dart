import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/prayer_engine.dart';
import 'package:wateera/state/app_state.dart';
import 'package:wateera/state/session_controller.dart';

import 'app_state_test.dart' show FakeQuietMode;

void main() {
  setUpAll(PrayerEngine.ensureTimezones);

  late FixedClock clock;
  late AppState app;

  setUp(() async {
    clock = FixedClock(DateTime.utc(2026, 12, 10, 7));
    app = AppState(
      store: MemoryStore(),
      clock: clock,
      quietMode: FakeQuietMode(),
      autoTick: false,
    );
    await app.init();
  });

  tearDown(() => app.dispose());

  test('الجلسة بتمشي بالوقت المطلق مش بالعدّ', () {
    final SessionController session = app.session;
    session.start(25);
    expect(session.phase, SessionPhase.running);
    expect(session.remainingSeconds, 1500);

    clock.value = clock.now().add(const Duration(minutes: 10));
    session.tick();

    expect(session.remainingSeconds, 900);
    expect(session.elapsedSeconds, 600);
    expect(session.progress, closeTo(0.4, 0.01));
  });

  test('الجلسة المكتملة بتتسجل في السجل', () {
    final SessionController session = app.session;
    session.start(25);
    clock.value = clock.now().add(const Duration(minutes: 25));
    session.tick();

    expect(session.phase, SessionPhase.finished);
    expect(session.completed, isTrue);
    expect(app.sessions.length, 1);
    expect(app.sessions.first.actualSeconds, 1500);
    expect(app.sessions.first.plannedMinutes, 25);
  });

  test('الإيقاف المؤقت بيوقف العد وما بيضيعش الوقت', () {
    final SessionController session = app.session;
    session.start(45);
    clock.value = clock.now().add(const Duration(minutes: 5));
    session.tick();
    session.pause();
    expect(session.phase, SessionPhase.paused);
    expect(session.remainingSeconds, 2400);

    clock.value = clock.now().add(const Duration(minutes: 30));
    session.tick();
    expect(session.remainingSeconds, 2400);

    session.resume();
    expect(session.phase, SessionPhase.running);
    clock.value = clock.now().add(const Duration(minutes: 40));
    session.tick();
    expect(session.phase, SessionPhase.finished);
    expect(app.sessions.first.actualSeconds, 2700);
  });

  test('الأذان بيوقف الجلسة ويرجعها من نفس اللحظة', () {
    final SessionController session = app.session;
    session.start(45);
    clock.value = clock.now().add(const Duration(minutes: 15));
    session.tick();

    session.onPrayerArrival(PrayerKey.dhuhr);
    expect(session.phase, SessionPhase.prayerBreak);
    expect(session.breakPrayer, PrayerKey.dhuhr);
    expect(session.stoppedByAdhan, isTrue);
    expect(session.remainingSeconds, 1800);

    clock.value = clock.now().add(const Duration(minutes: 12));
    session.tick();
    expect(session.remainingSeconds, 1800, reason: 'وقت الصلاة مش بيتحسب على الجلسة');

    session.resume();
    expect(session.phase, SessionPhase.running);
    clock.value = clock.now().add(const Duration(minutes: 30));
    session.tick();
    expect(session.phase, SessionPhase.finished);
    expect(app.sessions.first.stoppedByAdhan, isTrue);
  });

  test('إنهاء الجلسة بدري بيسجل الجزء اللي اتعمل', () {
    final SessionController session = app.session;
    session.start(90);
    clock.value = clock.now().add(const Duration(minutes: 20));
    session.tick();
    session.end();

    expect(session.phase, SessionPhase.finished);
    expect(session.completed, isFalse);
    expect(app.sessions.length, 1);
    expect(app.sessions.first.actualSeconds, 1200);
    expect(app.sessions.first.completed, isFalse);
  });

  test('الأذان من غير جلسة شغالة مش بيعمل حاجة', () {
    final SessionController session = app.session;
    session.onPrayerArrival(PrayerKey.asr);
    expect(session.phase, SessionPhase.idle);
  });
}
