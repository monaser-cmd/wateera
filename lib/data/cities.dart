import 'dart:math' as math;

import '../core/l10n.dart';
import 'models.dart';

/// مدن جاهزة، بتوقيتها المحلي (IANA) وبطريقتها المعتادة.
const List<City> kCities = <City>[
  City(id: 'alexandria', nameAr: 'الإسكندرية', nameEn: 'Alexandria', countryAr: 'مصر', countryEn: 'Egypt', latitude: 31.2001, longitude: 29.9187, timezone: 'Africa/Cairo', defaultMethod: CalcMethod.egyptian),
  City(id: 'cairo', nameAr: 'القاهرة', nameEn: 'Cairo', countryAr: 'مصر', countryEn: 'Egypt', latitude: 30.0444, longitude: 31.2357, timezone: 'Africa/Cairo', defaultMethod: CalcMethod.egyptian),
  City(id: 'giza', nameAr: 'الجيزة', nameEn: 'Giza', countryAr: 'مصر', countryEn: 'Egypt', latitude: 30.0131, longitude: 31.2089, timezone: 'Africa/Cairo', defaultMethod: CalcMethod.egyptian),
  City(id: 'mansoura', nameAr: 'المنصورة', nameEn: 'Mansoura', countryAr: 'مصر', countryEn: 'Egypt', latitude: 31.0409, longitude: 31.3785, timezone: 'Africa/Cairo', defaultMethod: CalcMethod.egyptian),
  City(id: 'aswan', nameAr: 'أسوان', nameEn: 'Aswan', countryAr: 'مصر', countryEn: 'Egypt', latitude: 24.0889, longitude: 32.8998, timezone: 'Africa/Cairo', defaultMethod: CalcMethod.egyptian),
  City(id: 'riyadh', nameAr: 'الرياض', nameEn: 'Riyadh', countryAr: 'السعودية', countryEn: 'Saudi Arabia', latitude: 24.7136, longitude: 46.6753, timezone: 'Asia/Riyadh', defaultMethod: CalcMethod.ummAlQura),
  City(id: 'jeddah', nameAr: 'جدة', nameEn: 'Jeddah', countryAr: 'السعودية', countryEn: 'Saudi Arabia', latitude: 21.4858, longitude: 39.1925, timezone: 'Asia/Riyadh', defaultMethod: CalcMethod.ummAlQura),
  City(id: 'makkah', nameAr: 'مكة المكرمة', nameEn: 'Makkah', countryAr: 'السعودية', countryEn: 'Saudi Arabia', latitude: 21.4225, longitude: 39.8262, timezone: 'Asia/Riyadh', defaultMethod: CalcMethod.ummAlQura),
  City(id: 'madinah', nameAr: 'المدينة المنورة', nameEn: 'Madinah', countryAr: 'السعودية', countryEn: 'Saudi Arabia', latitude: 24.4672, longitude: 39.6111, timezone: 'Asia/Riyadh', defaultMethod: CalcMethod.ummAlQura),
  City(id: 'dammam', nameAr: 'الدمام', nameEn: 'Dammam', countryAr: 'السعودية', countryEn: 'Saudi Arabia', latitude: 26.4207, longitude: 50.0888, timezone: 'Asia/Riyadh', defaultMethod: CalcMethod.ummAlQura),
  City(id: 'dubai', nameAr: 'دبي', nameEn: 'Dubai', countryAr: 'الإمارات', countryEn: 'UAE', latitude: 25.2048, longitude: 55.2708, timezone: 'Asia/Dubai', defaultMethod: CalcMethod.dubai),
  City(id: 'abudhabi', nameAr: 'أبوظبي', nameEn: 'Abu Dhabi', countryAr: 'الإمارات', countryEn: 'UAE', latitude: 24.4539, longitude: 54.3773, timezone: 'Asia/Dubai', defaultMethod: CalcMethod.dubai),
  City(id: 'sharjah', nameAr: 'الشارقة', nameEn: 'Sharjah', countryAr: 'الإمارات', countryEn: 'UAE', latitude: 25.3463, longitude: 55.4209, timezone: 'Asia/Dubai', defaultMethod: CalcMethod.dubai),
  City(id: 'doha', nameAr: 'الدوحة', nameEn: 'Doha', countryAr: 'قطر', countryEn: 'Qatar', latitude: 25.2854, longitude: 51.5310, timezone: 'Asia/Qatar', defaultMethod: CalcMethod.qatar),
  City(id: 'kuwait', nameAr: 'مدينة الكويت', nameEn: 'Kuwait City', countryAr: 'الكويت', countryEn: 'Kuwait', latitude: 29.3759, longitude: 47.9774, timezone: 'Asia/Kuwait', defaultMethod: CalcMethod.kuwait),
  City(id: 'manama', nameAr: 'المنامة', nameEn: 'Manama', countryAr: 'البحرين', countryEn: 'Bahrain', latitude: 26.2285, longitude: 50.5860, timezone: 'Asia/Bahrain', defaultMethod: CalcMethod.ummAlQura),
  City(id: 'muscat', nameAr: 'مسقط', nameEn: 'Muscat', countryAr: 'عمان', countryEn: 'Oman', latitude: 23.5880, longitude: 58.3829, timezone: 'Asia/Muscat', defaultMethod: CalcMethod.ummAlQura),
  City(id: 'amman', nameAr: 'عمّان', nameEn: 'Amman', countryAr: 'الأردن', countryEn: 'Jordan', latitude: 31.9539, longitude: 35.9106, timezone: 'Asia/Amman', defaultMethod: CalcMethod.muslimWorldLeague),
  City(id: 'beirut', nameAr: 'بيروت', nameEn: 'Beirut', countryAr: 'لبنان', countryEn: 'Lebanon', latitude: 33.8938, longitude: 35.5018, timezone: 'Asia/Beirut', defaultMethod: CalcMethod.muslimWorldLeague),
  City(id: 'baghdad', nameAr: 'بغداد', nameEn: 'Baghdad', countryAr: 'العراق', countryEn: 'Iraq', latitude: 33.3152, longitude: 44.3661, timezone: 'Asia/Baghdad', defaultMethod: CalcMethod.karachi),
  City(id: 'khartoum', nameAr: 'الخرطوم', nameEn: 'Khartoum', countryAr: 'السودان', countryEn: 'Sudan', latitude: 15.5007, longitude: 32.5599, timezone: 'Africa/Khartoum', defaultMethod: CalcMethod.egyptian),
  City(id: 'casablanca', nameAr: 'الدار البيضاء', nameEn: 'Casablanca', countryAr: 'المغرب', countryEn: 'Morocco', latitude: 33.5731, longitude: -7.5898, timezone: 'Africa/Casablanca', defaultMethod: CalcMethod.muslimWorldLeague),
  City(id: 'algiers', nameAr: 'الجزائر', nameEn: 'Algiers', countryAr: 'الجزائر', countryEn: 'Algeria', latitude: 36.7538, longitude: 3.0588, timezone: 'Africa/Algiers', defaultMethod: CalcMethod.muslimWorldLeague),
  City(id: 'tunis', nameAr: 'تونس', nameEn: 'Tunis', countryAr: 'تونس', countryEn: 'Tunisia', latitude: 36.8065, longitude: 10.1815, timezone: 'Africa/Tunis', defaultMethod: CalcMethod.muslimWorldLeague),
  City(id: 'istanbul', nameAr: 'إسطنبول', nameEn: 'Istanbul', countryAr: 'تركيا', countryEn: 'Turkey', latitude: 41.0082, longitude: 28.9784, timezone: 'Europe/Istanbul', defaultMethod: CalcMethod.turkey),
  City(id: 'london', nameAr: 'لندن', nameEn: 'London', countryAr: 'بريطانيا', countryEn: 'UK', latitude: 51.5072, longitude: -0.1276, timezone: 'Europe/London', defaultMethod: CalcMethod.muslimWorldLeague),
  City(id: 'paris', nameAr: 'باريس', nameEn: 'Paris', countryAr: 'فرنسا', countryEn: 'France', latitude: 48.8566, longitude: 2.3522, timezone: 'Europe/Paris', defaultMethod: CalcMethod.muslimWorldLeague),
  City(id: 'berlin', nameAr: 'برلين', nameEn: 'Berlin', countryAr: 'ألمانيا', countryEn: 'Germany', latitude: 52.5200, longitude: 13.4050, timezone: 'Europe/Berlin', defaultMethod: CalcMethod.muslimWorldLeague),
  City(id: 'newyork', nameAr: 'نيويورك', nameEn: 'New York', countryAr: 'أمريكا', countryEn: 'USA', latitude: 40.7128, longitude: -74.0060, timezone: 'America/New_York', defaultMethod: CalcMethod.northAmerica),
  City(id: 'toronto', nameAr: 'تورونتو', nameEn: 'Toronto', countryAr: 'كندا', countryEn: 'Canada', latitude: 43.6532, longitude: -79.3832, timezone: 'America/Toronto', defaultMethod: CalcMethod.northAmerica),
  City(id: 'kualalumpur', nameAr: 'كوالالمبور', nameEn: 'Kuala Lumpur', countryAr: 'ماليزيا', countryEn: 'Malaysia', latitude: 3.1390, longitude: 101.6869, timezone: 'Asia/Kuala_Lumpur', defaultMethod: CalcMethod.muslimWorldLeague),
  City(id: 'jakarta', nameAr: 'جاكرتا', nameEn: 'Jakarta', countryAr: 'إندونيسيا', countryEn: 'Indonesia', latitude: -6.2088, longitude: 106.8456, timezone: 'Asia/Jakarta', defaultMethod: CalcMethod.muslimWorldLeague),
  City(id: 'karachi', nameAr: 'كراتشي', nameEn: 'Karachi', countryAr: 'باكستان', countryEn: 'Pakistan', latitude: 24.8607, longitude: 67.0011, timezone: 'Asia/Karachi', defaultMethod: CalcMethod.karachi),
];

City cityById(String id) => kCities.firstWhere(
      (City city) => city.id == id,
      orElse: () => kCities.first,
    );

City resolveCity(AppSettings settings) {
  if (settings.useCustomLocation &&
      settings.customLatitude != null &&
      settings.customLongitude != null) {
    final City base = cityById(settings.cityId);
    return City(
      id: 'custom',
      nameAr: 'موقع مخصص',
      nameEn: 'Custom location',
      countryAr: base.countryAr,
      countryEn: base.countryEn,
      latitude: settings.customLatitude!,
      longitude: settings.customLongitude!,
      timezone: timezoneForCoordinates(settings.customLatitude!, settings.customLongitude!,
          fallback: base.timezone),
      defaultMethod: settings.method,
    );
  }
  return cityById(settings.cityId);
}

String cityLabel(City city, AppStrings s) => '${city.name(s)} · ${city.country(s)}';

/// المسافة بالكيلومتر بين نقطتين (هافرساين).
double distanceKm(double lat1, double lon1, double lat2, double lon2) {
  const double earthKm = 6371.0;
  const double deg = 0.017453292519943295;
  final double dLat = (lat2 - lat1) * deg;
  final double dLon = (lon2 - lon1) * deg;
  final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1 * deg) *
          math.cos(lat2 * deg) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return 2 * earthKm * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

/// توقيت موقع مخصص: أقرب مدينة معروفة هي اللي بتحدد المنطقة الزمنية، مش
/// المدينة الأساسية اللي المستخدم اختارها قبل كده. لو أقرب مدينة بعيدة جداً
/// (أكتر من ٦٠٠ كم) بنرجع للمدينة الأساسية بدل ما ناخد توقيت غلط بثقة.
String timezoneForCoordinates(double latitude, double longitude, {required String fallback}) {
  final City near = nearestCity(latitude, longitude);
  final double km = distanceKm(latitude, longitude, near.latitude, near.longitude);
  return km <= 600 ? near.timezone : fallback;
}

/// أقرب مدينة معروفة لنقطة على الخريطة.
City nearestCity(double latitude, double longitude) {
  City best = kCities.first;
  double bestKm = double.infinity;
  for (final City city in kCities) {
    final double km = distanceKm(latitude, longitude, city.latitude, city.longitude);
    if (km < bestKm) {
      bestKm = km;
      best = city;
    }
  }
  return best;
}
