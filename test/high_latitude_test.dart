import 'package:adhan/adhan.dart' as adhan;
import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/data/cities.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/services/prayer_engine.dart';

City at(double lat, double lon, String zone) => City(
      id: 'x',
      nameAr: 'x',
      nameEn: 'x',
      countryAr: 'x',
      countryEn: 'x',
      latitude: lat,
      longitude: lon,
      timezone: zone,
      defaultMethod: CalcMethod.muslimWorldLeague,
    );

void main() {
  test('خط عرض عالي في الصيف القطبي مبيرميش — واليوم كامل بتقدير', () {
    final PrayerDay day = PrayerEngine.dayFor(
      city: at(69.6492, 18.9553, 'Europe/Oslo'),
      cityDate: DateTime(2026, 6, 21),
      settings: const AppSettings(onboardingDone: true),
    );
    expect(day.estimated, isTrue);
    for (final PrayerKey key in prayerOrder) {
      expect(day.has(key), isTrue, reason: '$key ناقص');
    }
    DateTime? previous;
    for (final MapEntry<PrayerKey, DateTime> entry in day.entries) {
      if (previous != null) expect(entry.value.isAfter(previous), isTrue);
      previous = entry.value;
    }
  });

  test('خط عرض عالي في الشتاء القطبي مبيرميش برضه', () {
    final PrayerDay day = PrayerEngine.dayFor(
      city: at(69.6492, 18.9553, 'Europe/Oslo'),
      cityDate: DateTime(2026, 12, 21),
      settings: const AppSettings(onboardingDone: true),
    );
    expect(day.estimated, isTrue);
    expect(day.has(PrayerKey.fajr), isTrue);
  });

  test('خطة اليوم كاملة على خط عرض عالي من غير ما تقع', () {
    final DayPlan plan = PrayerEngine.planFor(
      city: at(69.6492, 18.9553, 'Europe/Oslo'),
      settings: const AppSettings(onboardingDone: true),
      now: DateTime.utc(2026, 6, 21, 10),
    );
    expect(plan.today.estimated, isTrue);
    expect(plan.segments, hasLength(5));
    expect(plan.nextPrayer.instant.isAfter(DateTime.utc(2026, 6, 21, 8)), isTrue);
    expect(plan.activeSegment.length.inMinutes, greaterThan(0));
  });

  test('القاهرة زي ما هي بالظبط ومش تقديرية', () {
    const AppSettings settings = AppSettings(onboardingDone: true, cityId: 'cairo');
    final City cairo = cityById('cairo');
    final PrayerDay day = PrayerEngine.dayFor(
      city: cairo,
      cityDate: DateTime(2026, 12, 10),
      settings: settings,
    );
    expect(day.estimated, isFalse);
    final adhan.PrayerTimes direct = adhan.PrayerTimes.utc(
      adhan.Coordinates(cairo.latitude, cairo.longitude),
      adhan.DateComponents(2026, 12, 10),
      PrayerEngine.parametersFor(settings),
    );
    expect(day.time(PrayerKey.fajr), direct.fajr);
    expect(day.time(PrayerKey.dhuhr), direct.dhuhr);
    expect(day.time(PrayerKey.isha), direct.isha);
  });

  test('الإسكندرية والرياض مش تقديرية', () {
    for (final String id in <String>['alexandria', 'riyadh', 'london']) {
      final PrayerDay day = PrayerEngine.dayFor(
        city: cityById(id),
        cityDate: DateTime(2026, 6, 21),
        settings: AppSettings(onboardingDone: true, cityId: id),
      );
      expect(day.estimated, isFalse, reason: id);
      expect(day.has(PrayerKey.isha), isTrue, reason: id);
    }
  });
}
