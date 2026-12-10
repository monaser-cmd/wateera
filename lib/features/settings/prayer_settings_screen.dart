import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/l10n.dart';
import '../../data/models.dart';
import '../../services/prayer_notifications.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'pickers.dart';

/// تفاصيل المواقيت: طريقة الحساب، المذهب، خطوط العرض، الدقايق، الإشعارات،
/// وتعديل الهجري. اتفصلت من الإعدادات عشان القايمة الرئيسية تفضل قصيرة.
class PrayerSettingsScreen extends StatelessWidget {
  const PrayerSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    final AppState app = context.watch<AppState>();
    final AppSettings settings = app.settings;

    return Scaffold(
      backgroundColor: Brand.background,
      appBar: AppBar(
        backgroundColor: Brand.background,
        surfaceTintColor: Brand.background,
        elevation: 0,
        title: Text(s.prayerTimes, style: Brand.heading(size: 19)),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: <Widget>[
            WateeraCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              child: Column(
                children: <Widget>[
          SettingsRow(
            leading: const Icon(Icons.explore_outlined),
            title: s.method,
            subtitle: '${settings.method.label(s)} · ${settings.method.angles(s)}',
            onTap: () async {
              final CalcMethod? picked =
                  await showMethodPicker(context, current: settings.method);
              if (picked == null || !context.mounted) return;
              await context.read<AppState>().patchSettings(
                  (AppSettings current) => current.copyWith(method: picked));
            },
          ),
          const Divider(height: 1, color: Brand.border),
          SettingsRow(
            leading: const Icon(Icons.wb_sunny_outlined),
            title: s.asrMadhab,
            subtitle: settings.hanafiAsr ? s.hanafi : s.shafi,
            onTap: () async {
              await context.read<AppState>().patchSettings(
                  (AppSettings current) => current.copyWith(hanafiAsr: !current.hanafiAsr));
            },
          ),
          const Divider(height: 1, color: Brand.border),
          SettingsRow(
            leading: const Icon(Icons.public),
            title: s.highLatitude,
            subtitle: settings.highLatitude.label(s),
            onTap: () async {
              final HighLatitudeChoice? picked = await showHighLatitudePicker(
                context,
                current: settings.highLatitude,
              );
              if (picked == null || !context.mounted) return;
              await context.read<AppState>().patchSettings(
                  (AppSettings current) => current.copyWith(highLatitude: picked));
            },
          ),
          const Divider(height: 1, color: Brand.border),
          SettingsRow(
            leading: const Icon(Icons.tune),
            title: s.adjustments,
            subtitle: settings.adjustments.isEmpty
                ? s.adjustmentsNote
                : settings.adjustments.entries
                    .map((MapEntry<String, int> e) =>
                        '${e.key} ${e.value > 0 ? '+' : ''}${e.value}')
                    .join(' · '),
            onTap: () async {
              final Map<String, int>? picked =
                  await showAdjustmentsSheet(context, current: settings.adjustments);
              if (picked == null || !context.mounted) return;
              await context.read<AppState>().patchSettings(
                  (AppSettings current) => current.copyWith(adjustments: picked));
            },
          ),
          const Divider(height: 1, color: Brand.border),
          SettingsRow(
            leading: const Icon(Icons.notifications_active_outlined),
            title: s.prayerNotifications,
            subtitle: s.prayerNotificationsBody,
            trailing: Switch(
              value: settings.prayerNotifications,
              onChanged: (bool value) async {
                await context.read<AppState>().patchSettings(
                    (AppSettings current) => current.copyWith(prayerNotifications: value));
                if (!context.mounted) return;
                await context.read<AppState>().refreshNotificationStatus();
              },
            ),
          ),
          const Divider(height: 1, color: Brand.border),
          SettingsRow(
            leading: const Icon(Icons.lock_clock_outlined),
            title: s.nextPrayerTicker,
            subtitle: s.nextPrayerTickerBody,
            trailing: Switch(
              value: settings.nextPrayerTicker,
              onChanged: (bool value) => context.read<AppState>().patchSettings(
                  (AppSettings current) => current.copyWith(nextPrayerTicker: value)),
            ),
          ),
          const Divider(height: 1, color: Brand.border),
          SettingsRow(
            leading: const Icon(Icons.alarm_outlined),
            title: s.adhanWarning,
            subtitle: s.adhanWarningBody,
            trailing: Switch(
              value: settings.adhanWarning,
              onChanged: (bool value) => context.read<AppState>().patchSettings(
                  (AppSettings current) => current.copyWith(adhanWarning: value)),
            ),
          ),
          if (settings.prayerNotifications) ...<Widget>[
            const Divider(height: 1, color: Brand.border),
            SettingsRow(
              leading: const Icon(Icons.info_outline),
              title: _notificationLabel(app.notificationStatus, s),
              trailing: app.notificationStatus == NotificationStatus.denied
                  ? TextButton(
                      onPressed: () =>
                          context.read<AppState>().requestNotificationPermission(),
                      child: Text(s.notificationsAllow, style: Brand.body(size: 13)),
                    )
                  : null,
            ),
          ],
          const Divider(height: 1, color: Brand.border),
          SettingsRow(
            leading: const Icon(Icons.calendar_month_outlined),
            title: s.hijriOffset,
            subtitle:
                '${toDigits(settings.hijriOffsetDays > 0 ? '+${settings.hijriOffsetDays}' : '${settings.hijriOffsetDays}', eastern: app.easternDigits)} ${s.days}',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                IconButton(
                  onPressed: () => context.read<AppState>().patchSettings((AppSettings c) =>
                      c.copyWith(hijriOffsetDays: (c.hijriOffsetDays - 1).clamp(-2, 2))),
                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                  color: Brand.textMuted,
                ),
                IconButton(
                  onPressed: () => context.read<AppState>().patchSettings((AppSettings c) =>
                      c.copyWith(hijriOffsetDays: (c.hijriOffsetDays + 1).clamp(-2, 2))),
                  icon: const Icon(Icons.add_circle_outline, size: 20),
                  color: Brand.textMuted,
                ),
              ],
            ),
          ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _notificationLabel(NotificationStatus status, AppStrings s) {
    switch (status) {
      case NotificationStatus.granted:
        return s.notificationsGranted;
      case NotificationStatus.denied:
        return s.notificationsDenied;
      case NotificationStatus.unsupported:
        return s.notificationsUnsupported;
    }
  }
}
