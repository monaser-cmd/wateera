import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:wateera/data/cities.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/services/prayer_engine.dart';

void main() {
  setUpAll(PrayerEngine.ensureTimezones);

  final City cairo = cityById('cairo');
  const AppSettings base = AppSettings(cityId: 'cairo');

  DateTime cityClock(DateTime instant, String zone) =>
      tz.TZDateTime.from(instant, tz.getLocation(zone));

  test('مواقيت القاهرة في يوم معروف بتطلع في الترتيب الصح وبتوقيت المدينة', () {
    final PrayerDay day = PrayerEngine.dayFor(
      city: cairo,
      cityDate: DateTime(2026, 12, 10),
      settings: base,
    );

    final List<DateTime> times = <DateTime>[
      day.time(PrayerKey.fajr),
      day.time(PrayerKey.sunrise),
      day.time(PrayerKey.dhuhr),
      day.time(PrayerKey.asr),
      day.time(PrayerKey.maghrib),
      day.time(PrayerKey.isha),
    ];

    for (int i = 1; i < times.length; i++) {
      expect(times[i].isAfter(times[i - 1]), isTrue,
          reason: 'كل وقت لازم يكون بعد اللي قبله');
    }

    final DateTime fajr = cityClock(times[0], 'Africa/Cairo');
    final DateTime maghrib = cityClock(times[4], 'Africa/Cairo');
    final DateTime isha = cityClock(times[5], 'Africa/Cairo');

    // القاهرة في ديسمبر: الفجر حوالي 5، المغرب حوالي 4:55 م.
    expect(fajr.hour, inInclusiveRange(4, 5));
    expect(maghrib.hour, 16);
    expect(isha.hour, inInclusiveRange(18, 19));
    expect(fajr.day, 10);
  });

  test('التوقيت الصيفي في القاهرة بيتظبط لوحده', () {
    final PrayerDay summer = PrayerEngine.dayFor(
      city: cairo,
      cityDate: DateTime(2026, 7, 1),
      settings: base,
    );
    final DateTime sunrise = cityClock(summer.time(PrayerKey.sunrise), 'Africa/Cairo');
    expect(sunrise.timeZoneOffset, const Duration(hours: 3));
    expect(sunrise.hour, inInclusiveRange(4, 6));
  });

  test('التعديل اليدوي بالدقايق بيزحّ الوقت بنفس المقدار', () {
    final PrayerDay plain = PrayerEngine.dayFor(
      city: cairo,
      cityDate: DateTime(2026, 12, 10),
      settings: base,
    );
    final PrayerDay shifted = PrayerEngine.dayFor(
      city: cairo,
      cityDate: DateTime(2026, 12, 10),
      settings: base.copyWith(adjustments: <String, int>{'fajr': 5, 'maghrib': -3}),
    );

    expect(
      shifted.time(PrayerKey.fajr).difference(plain.time(PrayerKey.fajr)),
      const Duration(minutes: 5),
    );
    expect(
      shifted.time(PrayerKey.maghrib).difference(plain.time(PrayerKey.maghrib)),
      const Duration(minutes: -3),
    );
  });

  test('مذهب العصر: الحنفي بيأخّر العصر', () {
    final PrayerDay shafi = PrayerEngine.dayFor(
      city: cairo,
      cityDate: DateTime(2026, 12, 10),
      settings: base,
    );
    final PrayerDay hanafi = PrayerEngine.dayFor(
      city: cairo,
      cityDate: DateTime(2026, 12, 10),
      settings: base.copyWith(hanafiAsr: true),
    );
    expect(hanafi.time(PrayerKey.asr).isAfter(shafi.time(PrayerKey.asr)), isTrue);
  });

  test('الوقفة الجاية والفترة الحالية بيتحسبوا صح', () {
    final DayPlan plan = PrayerEngine.planFor(
      city: cairo,
      settings: base,
      now: DateTime.utc(2026, 12, 10, 7, 0), // 9:00 ص بتوقيت القاهرة
    );

    expect(plan.nextPrayer.prayer, PrayerKey.dhuhr);
    expect(plan.untilNextPrayer.inMinutes, greaterThan(120));
    expect(plan.currentSegment, PrayerKey.fajr);
    expect(plan.activeSegment.start, PrayerKey.fajr);
    expect(plan.activeSegment.endAt, plan.today.time(PrayerKey.dhuhr));
  });

  test('بعد العشاء الفترة بتمتد لفجر بكرة', () {
    final DayPlan plan = PrayerEngine.planFor(
      city: cairo,
      settings: base,
      now: DateTime.utc(2026, 12, 10, 18, 0), // 8:00 م بتوقيت القاهرة
    );
    expect(plan.currentSegment, PrayerKey.isha);
    expect(plan.nextPrayer.prayer, PrayerKey.fajr);
    expect(plan.nextPrayer.cityTime.day, 11);
  });

  test('الفترات خمسة، وكل واحدة بتبدأ بوقفة', () {
    final DayPlan plan = PrayerEngine.planFor(
      city: cairo,
      settings: base,
      now: DateTime.utc(2026, 12, 10, 7, 0),
    );
    expect(plan.segments.length, 5);
    expect(
      plan.segments.map((DaySegment s) => s.start).toList(),
      <PrayerKey>[PrayerKey.fajr, PrayerKey.dhuhr, PrayerKey.asr, PrayerKey.maghrib, PrayerKey.isha],
    );
  });

  test('القبلة من القاهرة حوالي 136 درجة', () {
    expect(PrayerEngine.qiblaDegrees(cairo), closeTo(136.0, 2.0));
  });
}
