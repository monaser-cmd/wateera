import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/services/sensors.dart';

void main() {
  test('الانحراف المغناطيسي بيتضاف للسمت عشان الشمال يبقى حقيقي', () {
    expect(trueNorthAzimuth(magneticAzimuth: 10, declinationDegrees: 4.5), closeTo(14.5, 1e-9));
    expect(trueNorthAzimuth(magneticAzimuth: 350, declinationDegrees: 12), closeTo(2, 1e-9));
    expect(trueNorthAzimuth(magneticAzimuth: 5, declinationDegrees: -8), closeTo(357, 1e-9));
    expect(trueNorthAzimuth(magneticAzimuth: 0, declinationDegrees: 0), closeTo(0, 1e-9));
  });

  test('القراءة بتحوّل السمت المغناطيسي لسمت حقيقي بانحراف القناة', () {
    final CompassReading? reading = CompassReading.fromPlatform(<String, dynamic>{
      'azimuth': 10.0,
      'declination': 4.5,
      'tilt': 2.0,
      'accuracy': 3,
    });
    expect(reading, isNotNull);
    expect(reading!.magneticAzimuthDegrees, closeTo(10, 1e-9));
    expect(reading.declinationDegrees, closeTo(4.5, 1e-9));
    expect(reading.azimuthDegrees, closeTo(14.5, 1e-9));
  });

  test('لو الطرف الأصلي مبعتش انحراف، السمت بيفضل زي ما هو', () {
    final CompassReading? reading = CompassReading.fromPlatform(<String, dynamic>{'azimuth': 123.0});
    expect(reading, isNotNull);
    expect(reading!.azimuthDegrees, closeTo(123, 1e-9));
    expect(reading.declinationDegrees, 0);
  });

  test('قراءة من غير سمت بترجع null', () {
    expect(CompassReading.fromPlatform(<String, dynamic>{'tilt': 1.0}), isNull);
    expect(CompassReading.fromPlatform('نص'), isNull);
  });
}
