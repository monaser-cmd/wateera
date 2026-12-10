import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/core/format.dart';
import 'package:wateera/core/l10n.dart';

void main() {
  const AppStrings ar = AppStrings(arabic: true);
  const AppStrings en = AppStrings(arabic: false);

  test('الأرقام الغربية والهندية', () {
    expect(toDigits('12:45', eastern: false), '12:45');
    expect(toDigits('12:45', eastern: true), '١٢:٤٥');
  });

  test('الساعة بصيغة 12 ساعة', () {
    expect(clockTime(DateTime(2026, 12, 10, 5, 8), eastern: false, s: ar), '5:08 ص');
    expect(clockTime(DateTime(2026, 12, 10, 16, 55), eastern: false, s: ar), '4:55 م');
    expect(clockTime(DateTime(2026, 12, 10, 12, 0), eastern: false, s: en), '12:00 PM');
  });

  test('المدد بالعربي بجمع صحيح', () {
    expect(durationPhrase(const Duration(minutes: 1), ar), 'دقيقة');
    expect(durationPhrase(const Duration(minutes: 2), ar), 'دقيقتين');
    expect(durationPhrase(const Duration(minutes: 5), ar), '5 دقائق');
    expect(durationPhrase(const Duration(minutes: 40), ar), '40 دقيقة');
    expect(durationPhrase(const Duration(hours: 2), ar), 'ساعتين');
    expect(durationPhrase(const Duration(hours: 2, minutes: 14), ar), 'ساعتين و14 دقيقة');
    expect(durationPhrase(const Duration(hours: 3), ar), '3 ساعات');
  });

  test('المدد بالإنجليزي', () {
    expect(durationPhrase(const Duration(minutes: 1), en), '1 minute');
    expect(durationPhrase(const Duration(minutes: 45), en), '45 minutes');
    expect(durationPhrase(const Duration(hours: 2, minutes: 5), en), '2 hours and 5 minutes');
  });

  test('العدّاد بيظهر بصيغة دقيقة:ثانية', () {
    expect(countdown(1500, eastern: false), '25:00');
    expect(countdown(-4, eastern: false), '00:00');
    expect(countdown(65, eastern: true), '٠١:٠٥');
  });

  test('التاريخ الهجري بيتحسب ويطلع اسم شهر', () {
    final String hijri = hijriDate(DateTime(2026, 12, 10), ar, eastern: false);
    expect(hijri, contains('14'));
    expect(hijri.split(' ').length, 3);
  });

  test('مفتاح اليوم ثابت', () {
    expect(dayKey(DateTime(2026, 1, 5, 23, 59)), '2026-01-05');
  });
}
