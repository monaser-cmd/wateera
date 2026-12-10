import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/state/app_state.dart';

AppState buildApp(MemoryStore store, {DateTime? now}) {
  return AppState(
    store: store,
    clock: FixedClock(now ?? DateTime.utc(2026, 12, 10, 9, 30)),
    autoTick: false,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('تعليم صلاة بيتحفظ ويرجع بعد إعادة التحميل', () async {
    final MemoryStore store = MemoryStore(<String, String>{
      'wateera.settings.v1': jsonEncode(const AppSettings(onboardingDone: true).toJson()),
    });
    final AppState app = buildApp(store);
    await app.init();

    await app.togglePrayed(PrayerKey.fajr);
    expect(app.isPrayedToday(PrayerKey.fajr), isTrue);

    // نفس التخزين، تطبيق جديد: العلامة لسه موجودة.
    final AppState reloaded = buildApp(store);
    await reloaded.init();
    expect(reloaded.isPrayedToday(PrayerKey.fajr), isTrue);
  });

  test('الضغط التاني بيشيل العلامة', () async {
    final MemoryStore store = MemoryStore(<String, String>{
      'wateera.settings.v1': jsonEncode(const AppSettings(onboardingDone: true).toJson()),
    });
    final AppState app = buildApp(store);
    await app.init();

    await app.togglePrayed(PrayerKey.fajr);
    expect(app.isPrayedToday(PrayerKey.fajr), isTrue);
    await app.togglePrayed(PrayerKey.fajr);
    expect(app.isPrayedToday(PrayerKey.fajr), isFalse);
  });

  test('الصلاة اللي وقتها ما جاش مش بتتقبل تعليم', () async {
    final MemoryStore store = MemoryStore(<String, String>{
      'wateera.settings.v1': jsonEncode(const AppSettings(onboardingDone: true).toJson()),
    });
    // ٩:٣٠ الصبح: الفجر فات، العشاء لسه.
    final AppState app = buildApp(store);
    await app.init();

    expect(app.canMarkPrayed(PrayerKey.fajr), isTrue);
    expect(app.canMarkPrayed(PrayerKey.isha), isFalse);
    await app.togglePrayed(PrayerKey.isha);
    expect(app.isPrayedToday(PrayerKey.isha), isFalse);
  });

  test('الشروق مش جزء من السجل', () async {
    final MemoryStore store = MemoryStore(<String, String>{
      'wateera.settings.v1': jsonEncode(const AppSettings(onboardingDone: true).toJson()),
    });
    final AppState app = buildApp(store);
    await app.init();

    await app.togglePrayed(PrayerKey.sunrise);
    expect(app.isPrayedToday(PrayerKey.sunrise), isFalse);
  });

  test('العلامات الأقدم من ٩٠ يوم بتتشال عند التحميل', () async {
    final String oldDay = '2026-08-01';
    final MemoryStore store = MemoryStore(<String, String>{
      'wateera.settings.v1': jsonEncode(const AppSettings(onboardingDone: true).toJson()),
      'wateera.prayers.v1': jsonEncode(<Map<String, Object?>>[
        <String, Object?>{'day': oldDay, 'prayer': 'fajr', 'at': 1},
        <String, Object?>{'day': '2026-12-10', 'prayer': 'fajr', 'at': 2},
      ]),
    });
    final AppState app = buildApp(store);
    await app.init();

    expect(app.isPrayedToday(PrayerKey.fajr), isTrue);
    final String? raw = await store.read('wateera.prayers.v1');
    expect(raw, isNotNull);
    expect(raw!.contains(oldDay), isFalse);
  });
}
