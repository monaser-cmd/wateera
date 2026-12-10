import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/prayer_notifications.dart';
import 'package:wateera/state/app_state.dart';

class FakeNotifications implements PrayerNotificationService {
  List<PrayerAlarmItem> scheduled = <PrayerAlarmItem>[];
  int cancelCount = 0;
  bool grant = true;
  bool? tickerEnabled;
  String? tickerTitle;
  int? tickerAtMs;

  @override
  Future<NotificationStatus> status() async => NotificationStatus.granted;

  @override
  Future<bool> requestPermission() async => grant;

  @override
  Future<int> schedule(List<PrayerAlarmItem> items) async {
    scheduled = items;
    return items.length;
  }

  @override
  Future<void> cancelAll() async {
    cancelCount++;
  }

  @override
  Future<void> ticker({required String title, required int atMs, required bool enabled}) async {
    tickerEnabled = enabled;
    tickerTitle = title;
    tickerAtMs = atMs;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('المنبهات بتتجدول لأيام قدام مش ليومين بس', () async {
    final FakeNotifications notifications = FakeNotifications();
    final AppState app = AppState(
      store: MemoryStore(<String, String>{
        'wateera.settings.v1': jsonEncode(
          const AppSettings(onboardingDone: true, prayerNotifications: true).toJson(),
        ),
      }),
      clock: FixedClock(DateTime.utc(2026, 12, 10, 9, 30)),
      notifications: notifications,
      autoTick: false,
    );
    await app.init();

    final Set<String> days = notifications.scheduled
        .map((PrayerAlarmItem item) {
          final DateTime t = item.at.toUtc();
          return '${t.year}-${t.month}-${t.day}';
        })
        .toSet();

    expect(days.length, greaterThanOrEqualTo(7),
        reason: 'المنبهات لازم تغطي ٧ أيام على الأقل، لكنها بتغطي ${days.length}');
    expect(notifications.scheduled.length, greaterThanOrEqualTo(35));
  });

  test('المنبهات كلها ليها id مختلف', () async {
    final FakeNotifications notifications = FakeNotifications();
    final AppState app = AppState(
      store: MemoryStore(<String, String>{
        'wateera.settings.v1': jsonEncode(
          const AppSettings(
            onboardingDone: true,
            prayerNotifications: true,
            adhanWarning: true,
          ).toJson(),
        ),
      }),
      clock: FixedClock(DateTime.utc(2026, 12, 10, 9, 30)),
      notifications: notifications,
      autoTick: false,
    );
    await app.init();

    final List<int> ids = notifications.scheduled.map((PrayerAlarmItem i) => i.id).toList();
    expect(ids.length, ids.toSet().length, reason: 'في id مكرر، يعني منبه بيمسح منبه');
  });

  test('الإشعار الدائم بيتدفع بوقت الصلاة الجاية لما المفتاح شغال', () async {
    final FakeNotifications notifications = FakeNotifications();
    final AppState app = AppState(
      store: MemoryStore(<String, String>{
        'wateera.settings.v1': jsonEncode(
          const AppSettings(onboardingDone: true, nextPrayerTicker: true).toJson(),
        ),
      }),
      clock: FixedClock(DateTime.utc(2026, 12, 10, 9, 30)),
      notifications: notifications,
      autoTick: false,
    );
    await app.init();

    expect(notifications.tickerEnabled, isTrue);
    expect(notifications.tickerTitle, isNotNull);
    expect(
      notifications.tickerAtMs,
      app.plan.nextPrayer.cityTime.millisecondsSinceEpoch,
    );
  });

  test('المفتاح المقفول بيبعت إلغاء للإشعار الدائم', () async {
    final FakeNotifications notifications = FakeNotifications();
    final AppState app = AppState(
      store: MemoryStore(<String, String>{
        'wateera.settings.v1': jsonEncode(
          const AppSettings(onboardingDone: true, nextPrayerTicker: false).toJson(),
        ),
      }),
      clock: FixedClock(DateTime.utc(2026, 12, 10, 9, 30)),
      notifications: notifications,
      autoTick: false,
    );
    await app.init();

    expect(notifications.tickerEnabled, isFalse);
  });
}
