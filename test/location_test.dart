import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/data/cities.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/location.dart';
import 'package:wateera/services/prayer_engine.dart';
import 'package:wateera/state/app_state.dart';

import 'app_state_test.dart' show FakeQuietMode;

class FakeLocation implements LocationService {
  FakeLocation(this.result);

  LocationResult result;
  int calls = 0;

  @override
  Future<LocationResult> current() async {
    calls++;
    return result;
  }
}

Future<AppState> bootLocation(FakeLocation location) async {
  PrayerEngine.ensureTimezones();
  final AppState app = AppState(
    store: MemoryStore(<String, String>{
      'wateera.settings.v1':
          '{"onboardingDone":true,"cityId":"cairo","method":"egyptian"}',
    }),
    clock: FixedClock(DateTime.utc(2026, 12, 10, 7, 5)),
    quietMode: FakeQuietMode(),
    location: location,
    autoTick: false,
  );
  await app.init();
  return app;
}

void main() {
  test('أقرب مدينة للإسكندرية هي الإسكندرية', () {
    expect(nearestCity(31.20, 29.92).id, 'alexandria');
  });

  test('المسافة بين القاهرة والإسكندرية في حدود المعقول', () {
    final double km = distanceKm(31.2001, 29.9187, 30.0444, 31.2357);
    expect(km, greaterThan(160));
    expect(km, lessThan(200));
  });

  test('موقع قريب من مدينة بيختار المدينة نفسها', () async {
    final FakeLocation location = FakeLocation(
      const LocationResult(
        LocationOutcome.resolved,
        LocationFix(latitude: 31.21, longitude: 29.93),
      ),
    );
    final AppState app = await bootLocation(location);

    final LocationResult result = await app.useDeviceLocation();

    expect(result.outcome, LocationOutcome.resolved);
    expect(app.settings.cityId, 'alexandria');
    expect(app.settings.useCustomLocation, isFalse);
    expect(app.city.nameAr, 'الإسكندرية');
  });

  test('موقع بعيد عن أي مدينة بيتحفظ كموقع مخصص', () async {
    final FakeLocation location = FakeLocation(
      const LocationResult(
        LocationOutcome.resolved,
        LocationFix(latitude: 26.5, longitude: 15.5),
      ),
    );
    final AppState app = await bootLocation(location);

    await app.useDeviceLocation();

    expect(app.settings.useCustomLocation, isTrue);
    expect(app.settings.customLatitude, closeTo(26.5, 0.001));
    expect(app.settings.customLongitude, closeTo(15.5, 0.001));
    expect(app.city.latitude, closeTo(26.5, 0.001));
  });

  test('رفض الإذن بيسيب الإعدادات زي ما هي', () async {
    final FakeLocation location =
        FakeLocation(const LocationResult(LocationOutcome.denied, null));
    final AppState app = await bootLocation(location);

    final LocationResult result = await app.useDeviceLocation();

    expect(result.outcome, LocationOutcome.denied);
    expect(app.settings.cityId, 'cairo');
    expect(app.settings.useCustomLocation, isFalse);
  });

  test('مفيش إشارة موقع بيسيب الإعدادات زي ما هي', () async {
    final FakeLocation location =
        FakeLocation(const LocationResult(LocationOutcome.unavailable, null));
    final AppState app = await bootLocation(location);

    final LocationResult result = await app.useDeviceLocation();

    expect(result.outcome, LocationOutcome.unavailable);
    expect(app.settings.cityId, 'cairo');
  });
}
