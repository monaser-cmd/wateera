import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/core/l10n.dart';

void main() {
  test('اسم الوقفة بعد الأذان بيقول وقفة مش قفل', () {
    expect(const AppStrings(arabic: true).prayerLock, 'وقفة بعد الأذان');
    expect(const AppStrings(arabic: false).prayerLock, 'Pause after adhan');
  });

  test('مفيش نص عربي في التطبيق لسه بيوعد بقفل بعد الأذان', () {
    final AppStrings ar = const AppStrings(arabic: true);
    final List<String> all = <String>[
      ar.prayerLock,
      ar.prayerLockBody,
    ];
    for (final String text in all) {
      expect(text.contains('قفل بعد الأذان'), isFalse, reason: text);
    }
  });
}
