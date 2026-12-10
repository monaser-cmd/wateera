import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/core/format.dart';
import 'package:wateera/core/l10n.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/prayer_engine.dart';
import 'package:wateera/state/app_state.dart';

import 'app_state_test.dart' show FakeQuietMode;

void main() {
  setUpAll(PrayerEngine.ensureTimezones);

  test('إعدادات قديمة من غير الحقول الجديدة بتتحمّل بالافتراضي', () {
    // نسخة محفوظة قبل ما نضيف blockedPackagesChosen و nextPrayerTicker.
    final AppSettings old = AppSettings.fromJson(<String, dynamic>{
      'onboardingDone': true,
      'cityId': 'cairo',
      'method': 'egyptian',
      'blockedPackages': <String>['com.example.one'],
    });

    expect(old.cityId, 'cairo');
    expect(old.blockedPackages, <String>['com.example.one']);
    expect(old.blockedPackagesChosen, isFalse);
    expect(old.nextPrayerTicker, isFalse);
  });

  test('نسخة احتياطية تالفة مش بتلمس الإعدادات', () async {
    final AppState app = AppState(
      store: MemoryStore(<String, String>{}),
      clock: FixedClock(DateTime.utc(2026, 12, 10, 7, 5)),
      quietMode: FakeQuietMode(),
      autoTick: false,
    );
    await app.init();
    await app.patchSettings((AppSettings s) => s.copyWith(cityId: 'cairo'));

    await expectLater(app.importBackup('{مش JSON'), throwsA(anything));
    expect(app.settings.cityId, 'cairo');

    await expectLater(
        app.importBackup(jsonEncode(<String, dynamic>{'settings': 'x'})), throwsA(anything));
    expect(app.settings.cityId, 'cairo');
  });

  test('التاريخ الهجري متطابق مع اليوم المعروف', () {
    const AppStrings ar = AppStrings(arabic: true);
    final String label = hijriDate(DateTime.utc(2026, 12, 10, 12), ar, eastern: false);
    expect(label, contains('1448'));
    expect(label, contains('رجب'));
  });
}
