import 'package:adhan/adhan.dart' as adhan;
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/format.dart';
import '../core/l10n.dart';
import '../data/cities.dart';
import '../data/models.dart';

/// مواقيت يوم واحد، كُل لحظة فيها وقت مطلق (UTC) بيتعرض بتوقيت المدينة.
class PrayerDay {
  PrayerDay({
    required this.cityDate,
    required Map<PrayerKey, DateTime> times,
    this.estimated = false,
  }) : _times = Map<PrayerKey, DateTime>.unmodifiable(times);

  final DateTime cityDate;

  /// true لو المواقيت محسوبة على أقرب خط عرض فيه شروق وغروب، لأن المكان
  /// الأصلي في ليل أو نهار قطبي (الشمس مش بتغيب أو مش بتطلع).
  final bool estimated;
  final Map<PrayerKey, DateTime> _times;

  DateTime time(PrayerKey key) => _times[key]!;

  bool has(PrayerKey key) => _times.containsKey(key);

  Iterable<MapEntry<PrayerKey, DateTime>> get entries => _times.entries;
}

class PrayerMoment {
  const PrayerMoment({
    required this.prayer,
    required this.instant,
    required this.cityTime,
  });

  final PrayerKey prayer;
  final DateTime instant;
  final tz.TZDateTime cityTime;
}

/// فترة من اليوم بتبدأ بوقفة وتنتهي باللي بعدها.
class DaySegment {
  const DaySegment({
    required this.start,
    required this.startAt,
    required this.endAt,
    required this.isCurrent,
  });

  final PrayerKey start;
  final DateTime startAt;
  final DateTime endAt;
  final bool isCurrent;

  Duration get length => endAt.difference(startAt);
}

class DayPlan {
  DayPlan({
    required this.city,
    required this.settings,
    required this.now,
    required this.today,
    required this.tomorrow,
  });

  final City city;
  final AppSettings settings;
  final DateTime now;
  final PrayerDay today;
  final PrayerDay tomorrow;

  tz.Location get location => PrayerEngine.locationFor(city);

  tz.TZDateTime get cityNow => tz.TZDateTime.from(now, location);

  DateTime cityTimeOf(PrayerKey key, {bool tomorrowDay = false}) =>
      (tomorrowDay ? tomorrow : today).time(key);

  PrayerMoment get nextPrayer {
    for (final PrayerKey key in prayerOrder) {
      if (!key.isPrayer) continue;
      final DateTime instant = today.time(key);
      if (instant.isAfter(now)) {
        return PrayerMoment(
          prayer: key,
          instant: instant,
          cityTime: tz.TZDateTime.from(instant, location),
        );
      }
    }
    final DateTime fajrTomorrow = tomorrow.time(PrayerKey.fajr);
    return PrayerMoment(
      prayer: PrayerKey.fajr,
      instant: fajrTomorrow,
      cityTime: tz.TZDateTime.from(fajrTomorrow, location),
    );
  }

  Duration get untilNextPrayer => nextPrayer.instant.difference(now);

  /// الوقفة اللي إحنا جواها دلوقتي (اللي بدأت آخر مرة).
  PrayerKey get currentSegment {
    PrayerKey current = PrayerKey.isha;
    for (final PrayerKey key in prayerOrder) {
      if (!key.isPrayer) continue;
      if (today.time(key).isBefore(now) || today.time(key).isAtSameMomentAs(now)) {
        current = key;
      }
    }
    return current;
  }

  /// الفترات الخمس، من الفجر لفجر بكرة.
  List<DaySegment> get segments {
    final PrayerKey active = currentSegment;
    final List<PrayerKey> prayers =
        prayerOrder.where((PrayerKey key) => key.isPrayer).toList(growable: false);
    return <DaySegment>[
      for (int i = 0; i < prayers.length; i++)
        DaySegment(
          start: prayers[i],
          startAt: today.time(prayers[i]),
          endAt: i == prayers.length - 1
              ? tomorrow.time(PrayerKey.fajr)
              : today.time(prayers[i + 1]),
          isCurrent: prayers[i] == active,
        ),
    ];
  }

  DaySegment get activeSegment =>
      segments.firstWhere((DaySegment s) => s.isCurrent, orElse: () => segments.first);

  /// وقت الوقفة بالعرض، بتوقيت المدينة.
  String formattedTime(
    PrayerKey key, {
    required bool eastern,
    required AppStrings strings,
    bool tomorrowDay = false,
  }) {
    final DateTime instant = cityTimeOf(key, tomorrowDay: tomorrowDay);
    return clockTime(tz.TZDateTime.from(instant, location), eastern: eastern, s: strings);
  }

  String formattedNextPrayer({required bool eastern, required AppStrings strings}) =>
      clockTime(nextPrayer.cityTime, eastern: eastern, s: strings);
}

class PrayerEngine {
  PrayerEngine._();

  static bool _timezonesReady = false;

  static void ensureTimezones() {
    if (_timezonesReady) return;
    tzdata.initializeTimeZones();
    _timezonesReady = true;
  }

  static tz.Location locationFor(City city) {
    ensureTimezones();
    try {
      return tz.getLocation(city.timezone);
    } on Object {
      // منطقة زمنية مش معروفة: بنكمل بـUTC بدل ما الشاشة تقع.
      return tz.UTC;
    }
  }

  static adhan.CalculationMethod _methodFor(CalcMethod method) {
    switch (method) {
      case CalcMethod.egyptian:
        return adhan.CalculationMethod.egyptian;
      case CalcMethod.ummAlQura:
        return adhan.CalculationMethod.umm_al_qura;
      case CalcMethod.muslimWorldLeague:
        return adhan.CalculationMethod.muslim_world_league;
      case CalcMethod.dubai:
        return adhan.CalculationMethod.dubai;
      case CalcMethod.qatar:
        return adhan.CalculationMethod.qatar;
      case CalcMethod.kuwait:
        return adhan.CalculationMethod.kuwait;
      case CalcMethod.karachi:
        return adhan.CalculationMethod.karachi;
      case CalcMethod.turkey:
        return adhan.CalculationMethod.turkey;
      case CalcMethod.northAmerica:
        return adhan.CalculationMethod.north_america;
    }
  }

  static adhan.HighLatitudeRule _ruleFor(HighLatitudeChoice choice) {
    switch (choice) {
      case HighLatitudeChoice.middleOfNight:
        return adhan.HighLatitudeRule.middle_of_the_night;
      case HighLatitudeChoice.seventhOfNight:
        return adhan.HighLatitudeRule.seventh_of_the_night;
      case HighLatitudeChoice.twilightAngle:
        return adhan.HighLatitudeRule.twilight_angle;
    }
  }

  static adhan.CalculationParameters parametersFor(AppSettings settings) {
    final adhan.CalculationParameters params = _methodFor(settings.method).getParameters();
    params.madhab = settings.hanafiAsr ? adhan.Madhab.hanafi : adhan.Madhab.shafi;
    params.highLatitudeRule = _ruleFor(settings.highLatitude);
    params.adjustments = adhan.PrayerAdjustments(
      fajr: settings.adjustmentFor(PrayerKey.fajr),
      sunrise: settings.adjustmentFor(PrayerKey.sunrise),
      dhuhr: settings.adjustmentFor(PrayerKey.dhuhr),
      asr: settings.adjustmentFor(PrayerKey.asr),
      maghrib: settings.adjustmentFor(PrayerKey.maghrib),
      isha: settings.adjustmentFor(PrayerKey.isha),
    );
    return params;
  }

  /// أقصى خط عرض بنقدر نحسب عليه شروق وغروب. بعد كده الشمس ممكن متطلعش
  /// أو متغيبش خالص، ومكتبة الحساب بترمي في الحالة دي.
  static const double _maxComputableLatitude = 65.0;

  /// مواقيت يوم بتوقيت المدينة. الأوقات الراجعة لحظات مطلقة (UTC).
  ///
  /// عمرها ما بترمي: لو المكان على خط عرض عالي والشمس مش بتطلع/بتغيب، بنجرب
  /// قواعد خط العرض العالي (والافتراضي منتصف الليل)، ولو برضه مفيش شروق ولا
  /// غروب بنحسب على أقرب خط عرض ممكن ونعلّم اليوم إنه تقديري.
  static PrayerDay dayFor({
    required City city,
    required DateTime cityDate,
    required AppSettings settings,
  }) {
    final List<HighLatitudeChoice> rules = <HighLatitudeChoice>[
      settings.highLatitude,
      HighLatitudeChoice.middleOfNight,
      HighLatitudeChoice.seventhOfNight,
      HighLatitudeChoice.twilightAngle,
    ];
    for (final HighLatitudeChoice rule in rules) {
      try {
        return _compute(city, cityDate, settings.copyWith(highLatitude: rule));
      } on Object {
        // بنجرب القاعدة اللي بعدها.
      }
    }
    final City nearest = City(
      id: city.id,
      nameAr: city.nameAr,
      nameEn: city.nameEn,
      countryAr: city.countryAr,
      countryEn: city.countryEn,
      latitude: city.latitude.clamp(-_maxComputableLatitude, _maxComputableLatitude),
      longitude: city.longitude,
      timezone: city.timezone,
      defaultMethod: city.defaultMethod,
    );
    return _compute(nearest, cityDate, settings, estimated: true);
  }

  static PrayerDay _compute(
    City city,
    DateTime cityDate,
    AppSettings settings, {
    bool estimated = false,
  }) {
    ensureTimezones();
    final adhan.Coordinates coordinates =
        adhan.Coordinates(city.latitude, city.longitude);
    final adhan.PrayerTimes times = adhan.PrayerTimes.utc(
      coordinates,
      adhan.DateComponents(cityDate.year, cityDate.month, cityDate.day),
      parametersFor(settings),
    );
    return PrayerDay(
      cityDate: DateTime(cityDate.year, cityDate.month, cityDate.day),
      estimated: estimated,
      times: <PrayerKey, DateTime>{
        PrayerKey.fajr: times.fajr,
        PrayerKey.sunrise: times.sunrise,
        PrayerKey.dhuhr: times.dhuhr,
        PrayerKey.asr: times.asr,
        PrayerKey.maghrib: times.maghrib,
        PrayerKey.isha: times.isha,
      },
    );
  }

  /// خطة اليوم كاملة: مواقيت النهارده وبكرة، والوقفة الجاية، والفترات.
  static DayPlan planFor({
    required City city,
    required AppSettings settings,
    required DateTime now,
  }) {
    ensureTimezones();
    final tz.TZDateTime cityNow = tz.TZDateTime.from(now, locationFor(city));
    final DateTime todayDate = DateTime(cityNow.year, cityNow.month, cityNow.day);
    final DateTime tomorrowDate = todayDate.add(const Duration(days: 1));
    return DayPlan(
      city: city,
      settings: settings,
      now: now,
      today: dayFor(city: city, cityDate: todayDate, settings: settings),
      tomorrow: dayFor(city: city, cityDate: tomorrowDate, settings: settings),
    );
  }

  static DayPlan planForSettings({
    required AppSettings settings,
    required DateTime now,
  }) =>
      planFor(city: resolveCity(settings), settings: settings, now: now);

  /// اتجاه القبلة بالدرجات من الشمال.
  static double qiblaDegrees(City city) {
    ensureTimezones();
    return adhan.Qibla(adhan.Coordinates(city.latitude, city.longitude)).direction;
  }
}
