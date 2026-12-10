import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/data/cities.dart';
import 'package:wateera/data/models.dart';

AppSettings custom({required double lat, required double lon, String base = 'cairo'}) =>
    AppSettings(
      onboardingDone: true,
      cityId: base,
      useCustomLocation: true,
      customLatitude: lat,
      customLongitude: lon,
    );

void main() {
  test('موقع مخصص في الرياض بياخد توقيت الرياض مش توقيت المدينة الأساسية', () {
    final City city = resolveCity(custom(lat: 24.71, lon: 46.68));
    expect(city.timezone, 'Asia/Riyadh');
  });

  test('موقع مخصص في الإسكندرية بيفضل على توقيت مصر', () {
    final City city = resolveCity(custom(lat: 31.20, lon: 29.92, base: 'riyadh'));
    expect(city.timezone, 'Africa/Cairo');
  });

  test('موقع مخصص في لندن بياخد توقيت لندن لو المدينة موجودة في القايمة', () {
    final City city = resolveCity(custom(lat: 51.5072, lon: -0.1276));
    expect(city.timezone, 'Europe/London');
  });

  test('المدينة العادية من غير موقع مخصص بتفضل زي ما هي', () {
    expect(cityById('cairo').timezone, 'Africa/Cairo');
    expect(resolveCity(const AppSettings(onboardingDone: true, cityId: 'jeddah')).timezone, 'Asia/Riyadh');
  });
}
