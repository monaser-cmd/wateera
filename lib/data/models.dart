import '../core/l10n.dart';

/// الوقفات الخمس، والشروق للعلم بس (مش صلاة).
enum PrayerKey { fajr, sunrise, dhuhr, asr, maghrib, isha }

extension PrayerKeyLabels on PrayerKey {
  bool get isPrayer => this != PrayerKey.sunrise;

  String label(AppStrings s) {
    switch (this) {
      case PrayerKey.fajr:
        return s.fajr;
      case PrayerKey.sunrise:
        return s.sunrise;
      case PrayerKey.dhuhr:
        return s.dhuhr;
      case PrayerKey.asr:
        return s.asr;
      case PrayerKey.maghrib:
        return s.maghrib;
      case PrayerKey.isha:
        return s.isha;
    }
  }

  String get storageKey => name;
}

const List<PrayerKey> prayerOrder = <PrayerKey>[
  PrayerKey.fajr,
  PrayerKey.sunrise,
  PrayerKey.dhuhr,
  PrayerKey.asr,
  PrayerKey.maghrib,
  PrayerKey.isha,
];

/// الطرق المتاحة للحساب. الأسماء هنا للعرض، والحساب نفسه في محرك المواقيت.
enum CalcMethod { egyptian, ummAlQura, muslimWorldLeague, dubai, qatar, kuwait, karachi, turkey, northAmerica }

extension CalcMethodLabels on CalcMethod {
  String label(AppStrings s) {
    switch (this) {
      case CalcMethod.egyptian:
        return s.isArabic ? 'الهيئة المصرية العامة للمساحة' : 'Egyptian General Authority of Survey';
      case CalcMethod.ummAlQura:
        return s.isArabic ? 'أم القرى — مكة المكرمة' : 'Umm al-Qura, Makkah';
      case CalcMethod.muslimWorldLeague:
        return s.isArabic ? 'رابطة العالم الإسلامي' : 'Muslim World League';
      case CalcMethod.dubai:
        return s.isArabic ? 'الإمارات — دبي' : 'Dubai, UAE';
      case CalcMethod.qatar:
        return s.isArabic ? 'قطر' : 'Qatar';
      case CalcMethod.kuwait:
        return s.isArabic ? 'الكويت' : 'Kuwait';
      case CalcMethod.karachi:
        return s.isArabic ? 'جامعة العلوم الإسلامية — كراتشي' : 'University of Karachi';
      case CalcMethod.turkey:
        return s.isArabic ? 'تركيا — ديانت' : 'Turkey (Diyanet)';
      case CalcMethod.northAmerica:
        return s.isArabic ? 'أمريكا الشمالية — ISNA' : 'North America (ISNA)';
    }
  }

  /// الزوايا، بتتكتب في شاشة المواقيت عشان الشفافية.
  String angles(AppStrings s) {
    switch (this) {
      case CalcMethod.egyptian:
        return s.isArabic ? 'الفجر 19.5° · العشاء 17.5°' : 'Fajr 19.5° · Isha 17.5°';
      case CalcMethod.ummAlQura:
        return s.isArabic ? 'الفجر 18.5° · العشاء بعد المغرب بـ90 دقيقة' : 'Fajr 18.5° · Isha 90 min after Maghrib';
      case CalcMethod.muslimWorldLeague:
        return s.isArabic ? 'الفجر 18° · العشاء 17°' : 'Fajr 18° · Isha 17°';
      case CalcMethod.dubai:
        return s.isArabic ? 'الفجر 18.2° · العشاء 18.2°' : 'Fajr 18.2° · Isha 18.2°';
      case CalcMethod.qatar:
        return s.isArabic ? 'الفجر 18° · العشاء بعد المغرب بـ90 دقيقة' : 'Fajr 18° · Isha 90 min after Maghrib';
      case CalcMethod.kuwait:
        return s.isArabic ? 'الفجر 18° · العشاء 17.5°' : 'Fajr 18° · Isha 17.5°';
      case CalcMethod.karachi:
        return s.isArabic ? 'الفجر 18° · العشاء 18°' : 'Fajr 18° · Isha 18°';
      case CalcMethod.turkey:
        return s.isArabic ? 'الفجر 18° · العشاء 17°' : 'Fajr 18° · Isha 17°';
      case CalcMethod.northAmerica:
        return s.isArabic ? 'الفجر 15° · العشاء 15°' : 'Fajr 15° · Isha 15°';
    }
  }
}

enum HighLatitudeChoice { middleOfNight, seventhOfNight, twilightAngle }

extension HighLatitudeLabels on HighLatitudeChoice {
  String label(AppStrings s) {
    switch (this) {
      case HighLatitudeChoice.middleOfNight:
        return s.middleOfNight;
      case HighLatitudeChoice.seventhOfNight:
        return s.seventhOfNight;
      case HighLatitudeChoice.twilightAngle:
        return s.twilightAngle;
    }
  }
}

class City {
  const City({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.countryAr,
    required this.countryEn,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.defaultMethod,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final String countryAr;
  final String countryEn;
  final double latitude;
  final double longitude;

  /// اسم المنطقة الزمنية (IANA) — المواقيت بتتعرض بتوقيت المدينة نفسها.
  final String timezone;
  final CalcMethod defaultMethod;

  String name(AppStrings s) => s.isArabic ? nameAr : nameEn;
  String country(AppStrings s) => s.isArabic ? countryAr : countryEn;
}

/// إعدادات المستخدم. بتتخزن كـJSON على الجهاز.
class AppSettings {
  const AppSettings({
    this.cityId = 'alexandria',
    this.useCustomLocation = false,
    this.customLatitude,
    this.customLongitude,
    this.method = CalcMethod.egyptian,
    this.hanafiAsr = false,
    this.highLatitude = HighLatitudeChoice.middleOfNight,
    this.adjustments = const <String, int>{},
    this.durations = const <int>[25, 45, 90],
    this.defaultDuration = 25,
    this.arabic = true,
    this.easternDigits = false,
    this.quietModeEnabled = false,
    this.prayerNotifications = false,
    this.blockedPackages = const <String>[],
    this.blockedPackagesChosen = false,
    this.adhanWarning = true,
    this.travelCityId,
    this.travelUntil,
    this.prayerLockEnabled = false,
    this.prayerLockMinutes = 7,
    this.onboardingDone = false,
    this.hijriOffsetDays = 0,
    this.nextPrayerTicker = false,
  });

  final String cityId;
  final bool useCustomLocation;
  final double? customLatitude;
  final double? customLongitude;
  final CalcMethod method;
  final bool hanafiAsr;
  final HighLatitudeChoice highLatitude;

  /// تعديل بالدقايق لكل وقفة، مفتاحه اسم الوقفة.
  final Map<String, int> adjustments;
  final List<int> durations;
  final int defaultDuration;
  final bool arabic;
  final bool easternDigits;
  final bool quietModeEnabled;
  final bool prayerNotifications;

  /// الباكدجات اللي الهدوء بيقفلها. فاضية = استخدم القائمة الافتراضية.
  final List<String> blockedPackages;

  /// هل المستخدم اختار بنفسه؟ (فاضي + مختار = مبيدقش حاجة، مش "ارجع للافتراضي").
  final bool blockedPackagesChosen;

  /// تنبيه ١٠ دقايق قبل الأذان، عشان الجلسة تقف بهدوء.
  final bool adhanWarning;

  /// وضع السفر: مدينة مؤقتة وتاريخ نهايته (yyyy-mm-dd).
  final String? travelCityId;
  final String? travelUntil;
  final bool prayerLockEnabled;
  final int prayerLockMinutes;
  final bool onboardingDone;
  final int hijriOffsetDays;

  /// إشعار دائم صامت بالصلاة الجاية والوقت الباقي عليها.
  final bool nextPrayerTicker;

  int adjustmentFor(PrayerKey key) => adjustments[key.storageKey] ?? 0;

  AppSettings copyWith({
    String? cityId,
    bool? useCustomLocation,
    double? customLatitude,
    double? customLongitude,
    CalcMethod? method,
    bool? hanafiAsr,
    HighLatitudeChoice? highLatitude,
    Map<String, int>? adjustments,
    List<int>? durations,
    int? defaultDuration,
    bool? arabic,
    bool? easternDigits,
    bool? quietModeEnabled,
    bool? prayerNotifications,
    bool? nextPrayerTicker,
    List<String>? blockedPackages,
    bool? blockedPackagesChosen,
    bool? adhanWarning,
    String? travelCityId,
    String? travelUntil,
    bool? prayerLockEnabled,
    int? prayerLockMinutes,
    bool? onboardingDone,
    int? hijriOffsetDays,
  }) {
    return AppSettings(
      cityId: cityId ?? this.cityId,
      useCustomLocation: useCustomLocation ?? this.useCustomLocation,
      customLatitude: customLatitude ?? this.customLatitude,
      customLongitude: customLongitude ?? this.customLongitude,
      method: method ?? this.method,
      hanafiAsr: hanafiAsr ?? this.hanafiAsr,
      highLatitude: highLatitude ?? this.highLatitude,
      adjustments: adjustments ?? this.adjustments,
      durations: durations ?? this.durations,
      defaultDuration: defaultDuration ?? this.defaultDuration,
      arabic: arabic ?? this.arabic,
      easternDigits: easternDigits ?? this.easternDigits,
      quietModeEnabled: quietModeEnabled ?? this.quietModeEnabled,
      prayerNotifications: prayerNotifications ?? this.prayerNotifications,
      nextPrayerTicker: nextPrayerTicker ?? this.nextPrayerTicker,
      blockedPackages: blockedPackages ?? this.blockedPackages,
      blockedPackagesChosen: blockedPackagesChosen ?? this.blockedPackagesChosen,
      adhanWarning: adhanWarning ?? this.adhanWarning,
      travelCityId: travelCityId ?? this.travelCityId,
      travelUntil: travelUntil ?? this.travelUntil,
      prayerLockEnabled: prayerLockEnabled ?? this.prayerLockEnabled,
      prayerLockMinutes: prayerLockMinutes ?? this.prayerLockMinutes,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      hijriOffsetDays: hijriOffsetDays ?? this.hijriOffsetDays,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'cityId': cityId,
        'useCustomLocation': useCustomLocation,
        'customLatitude': customLatitude,
        'customLongitude': customLongitude,
        'method': method.name,
        'hanafiAsr': hanafiAsr,
        'highLatitude': highLatitude.name,
        'adjustments': adjustments,
        'durations': durations,
        'defaultDuration': defaultDuration,
        'arabic': arabic,
        'easternDigits': easternDigits,
        'quietModeEnabled': quietModeEnabled,
        'prayerNotifications': prayerNotifications,
        'nextPrayerTicker': nextPrayerTicker,
        'blockedPackages': blockedPackages,
        'blockedPackagesChosen': blockedPackagesChosen,
        'adhanWarning': adhanWarning,
        'travelCityId': travelCityId,
        'travelUntil': travelUntil,
        'prayerLockEnabled': prayerLockEnabled,
        'prayerLockMinutes': prayerLockMinutes,
        'onboardingDone': onboardingDone,
        'hijriOffsetDays': hijriOffsetDays,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final Object? rawAdjustments = json['adjustments'];
    final Map<String, int> adjustments = <String, int>{};
    if (rawAdjustments is Map) {
      rawAdjustments.forEach((Object? key, Object? value) {
        if (key is String && value is num) adjustments[key] = value.toInt();
      });
    }
    final List<int> durations = <int>[];
    final Object? rawDurations = json['durations'];
    if (rawDurations is List) {
      for (final Object? item in rawDurations) {
        if (item is num) durations.add(item.toInt());
      }
    }
    return AppSettings(
      cityId: json['cityId'] as String? ?? 'alexandria',
      useCustomLocation: json['useCustomLocation'] as bool? ?? false,
      customLatitude: (json['customLatitude'] as num?)?.toDouble(),
      customLongitude: (json['customLongitude'] as num?)?.toDouble(),
      method: CalcMethod.values.firstWhere(
        (CalcMethod m) => m.name == json['method'],
        orElse: () => CalcMethod.egyptian,
      ),
      hanafiAsr: json['hanafiAsr'] as bool? ?? false,
      highLatitude: HighLatitudeChoice.values.firstWhere(
        (HighLatitudeChoice r) => r.name == json['highLatitude'],
        orElse: () => HighLatitudeChoice.middleOfNight,
      ),
      adjustments: adjustments,
      durations: durations.isEmpty ? const <int>[25, 45, 90] : durations,
      defaultDuration: (json['defaultDuration'] as num?)?.toInt() ?? 25,
      arabic: json['arabic'] as bool? ?? true,
      easternDigits: json['easternDigits'] as bool? ?? false,
      quietModeEnabled: json['quietModeEnabled'] as bool? ?? false,
      prayerNotifications: json['prayerNotifications'] as bool? ?? false,
      nextPrayerTicker: json['nextPrayerTicker'] as bool? ?? false,
      adhanWarning: json['adhanWarning'] as bool? ?? true,
      travelCityId: json['travelCityId'] as String?,
      travelUntil: json['travelUntil'] as String?,
      blockedPackages: (json['blockedPackages'] as List<dynamic>?)
              ?.whereType<String>()
              .toList(growable: false) ??
          const <String>[],
      prayerLockEnabled: json['prayerLockEnabled'] as bool? ?? false,
      prayerLockMinutes: (json['prayerLockMinutes'] as num?)?.toInt() ?? 7,
      onboardingDone: json['onboardingDone'] as bool? ?? false,
      hijriOffsetDays: (json['hijriOffsetDays'] as num?)?.toInt() ?? 0,
    );
  }
}

/// جلسة تركيز مسجّلة.
class FocusSession {
  const FocusSession({
    required this.id,
    required this.startedAt,
    required this.endedAt,
    required this.plannedMinutes,
    required this.actualSeconds,
    required this.completed,
    this.stoppedByAdhan = false,
    this.taskId,
  });

  final String id;
  final DateTime startedAt;
  final DateTime endedAt;
  final int plannedMinutes;
  final int actualSeconds;
  final bool completed;
  final bool stoppedByAdhan;
  final String? taskId;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'startedAt': startedAt.toIso8601String(),
        'endedAt': endedAt.toIso8601String(),
        'plannedMinutes': plannedMinutes,
        'actualSeconds': actualSeconds,
        'completed': completed,
        'stoppedByAdhan': stoppedByAdhan,
        'taskId': taskId,
      };

  factory FocusSession.fromJson(Map<String, dynamic> json) => FocusSession(
        id: json['id'] as String,
        startedAt: DateTime.parse(json['startedAt'] as String),
        endedAt: DateTime.parse(json['endedAt'] as String),
        plannedMinutes: (json['plannedMinutes'] as num?)?.toInt() ?? 0,
        actualSeconds: (json['actualSeconds'] as num?)?.toInt() ?? 0,
        completed: json['completed'] as bool? ?? false,
        stoppedByAdhan: json['stoppedByAdhan'] as bool? ?? false,
        taskId: json['taskId'] as String?,
      );
}

/// مهمة صغيرة مربوطة بفترة من اليوم (الفترة بتبدأ بوقفة).
class DayTask {
  const DayTask({
    required this.id,
    required this.day,
    required this.title,
    required this.segment,
    this.done = false,
  });

  final String id;
  final String day;
  final String title;
  final PrayerKey segment;
  final bool done;

  DayTask copyWith({String? title, bool? done, PrayerKey? segment, String? day}) => DayTask(
        id: id,
        day: day ?? this.day,
        title: title ?? this.title,
        segment: segment ?? this.segment,
        done: done ?? this.done,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'day': day,
        'title': title,
        'segment': segment.name,
        'done': done,
      };

  factory DayTask.fromJson(Map<String, dynamic> json) => DayTask(
        id: json['id'] as String,
        day: json['day'] as String,
        title: json['title'] as String? ?? '',
        segment: PrayerKey.values.firstWhere(
          (PrayerKey k) => k.name == json['segment'],
          orElse: () => PrayerKey.fajr,
        ),
        done: json['done'] as bool? ?? false,
      );
}

/// علامة إن المستخدم صلّى وقفة معينة في يوم معين.
/// مفيش حقل «فاتت» ومفيش عدّاد: الغياب هو ببساطة مفيش علامة.
class PrayerMark {
  const PrayerMark({required this.day, required this.prayer, required this.at});

  final String day;
  final PrayerKey prayer;
  final int at;

  Map<String, Object?> toJson() => <String, Object?>{
        'day': day,
        'prayer': prayer.name,
        'at': at,
      };

  static PrayerMark? fromJson(Map<String, dynamic> json) {
    final Object? day = json['day'];
    final Object? name = json['prayer'];
    if (day is! String || name is! String) return null;
    final PrayerKey? key = PrayerKey.values
        .where((PrayerKey k) => k.name == name)
        .cast<PrayerKey?>()
        .firstWhere((PrayerKey? k) => k != null, orElse: () => null);
    if (key == null) return null;
    final Object? at = json['at'];
    return PrayerMark(day: day, prayer: key, at: at is int ? at : 0);
  }
}
