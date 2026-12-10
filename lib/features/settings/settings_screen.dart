import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../core/app_info.dart';
import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/l10n.dart';
import '../../data/cities.dart';
import '../../data/models.dart';
import '../../services/location.dart';
import '../../services/prayer_notifications.dart';
import '../../services/quiet_mode.dart';
import '../../state/app_state.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/common.dart';
import 'backup_screen.dart';
import 'blocked_apps_screen.dart';
import 'pickers.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    final AppState app = context.watch<AppState>();
    final AppSettings settings = app.settings;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: <Widget>[
          Text(s.settings, style: Brand.heading(size: 28)),
          const SizedBox(height: 18),
          SectionTitle(s.location),
          WateeraCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: <Widget>[
                SettingsRow(
                  leading: const Icon(Icons.place_outlined),
                  title: s.city,
                  subtitle: cityLabel(app.city, s),
                  onTap: () async {
                    final City? picked = await showCityPicker(context, current: app.city);
                    if (picked == null || !context.mounted) return;
                    await context.read<AppState>().patchSettings((AppSettings value) =>
                        value.copyWith(
                          cityId: picked.id,
                          method: picked.defaultMethod,
                          useCustomLocation: false,
                        ));
                  },
                ),
                const Divider(height: 1, color: Brand.border),
                const UseMyLocationRow(),
                const Divider(height: 1, color: Brand.border),
                SettingsRow(
                  leading: const Icon(Icons.my_location_outlined),
                  title: s.customLocation,
                  subtitle: settings.useCustomLocation
                      ? '${settings.customLatitude?.toStringAsFixed(3)} , ${settings.customLongitude?.toStringAsFixed(3)}'
                      : null,
                  trailing: Switch(
                    value: settings.useCustomLocation,
                    onChanged: (bool value) async {
                      if (!value) {
                        await context.read<AppState>().patchSettings(
                            (AppSettings current) => current.copyWith(useCustomLocation: false));
                        return;
                      }
                      final Offset? coords = await _askCoordinates(context, s);
                      if (coords == null) return;
                      if (!context.mounted) return;
                      await context.read<AppState>().patchSettings((AppSettings current) =>
                          current.copyWith(
                            useCustomLocation: true,
                            customLatitude: coords.dx,
                            customLongitude: coords.dy,
                          ));
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionTitle(s.travelMode),
          WateeraCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: <Widget>[
                SettingsRow(
                  leading: const Icon(Icons.flight_takeoff),
                  title: s.travelMode,
                  subtitle: app.isTravelling
                      ? '${cityLabel(app.city, s)} · ${s.untilDate} '
                          '${toDigits('${app.travelUntilDate?.day ?? ''}', eastern: app.easternDigits)}/'
                          '${toDigits('${app.travelUntilDate?.month ?? ''}', eastern: app.easternDigits)}'
                      : s.travelModeBody,
                  onTap: () async {
                    if (app.isTravelling) {
                      final bool? end = await showDialog<bool>(
                        context: context,
                        builder: (BuildContext ctx) => AlertDialog(
                          backgroundColor: Brand.background,
                          title: Text(s.travelMode, style: Brand.heading(size: 17)),
                          content: Text(s.travelEndAsk, style: Brand.body(size: 14)),
                          actions: <Widget>[
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(false),
                              child: Text(s.travelCancel, style: Brand.body(size: 14)),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(true),
                              child: Text(s.travelEnd, style: Brand.body(size: 14, color: Brand.accent)),
                            ),
                          ],
                        ),
                      );
                      if (end == true && context.mounted) {
                        await context.read<AppState>().endTravel();
                      }
                      return;
                    }
                    final City? picked = await showCityPicker(context, current: app.city);
                    if (picked == null || !context.mounted) return;
                    final int? days = await showWateeraSheet<int>(
                      context: context,
                      child: _TravelDaysSheet(city: picked),
                    );
                    if (days == null || !context.mounted) return;
                    await context.read<AppState>().startTravel(picked.id, days);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionTitle(s.prayerTimes),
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
          const SizedBox(height: 20),
          SectionTitle(s.sessionsSettings),
          WateeraCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: <Widget>[
                SettingsRow(
                  leading: const Icon(Icons.timer_outlined),
                  title: s.defaultDuration,
                  subtitle:
                      '${toDigits('${settings.defaultDuration}', eastern: app.easternDigits)} ${s.minutesShort}',
                  onTap: () async {
                    final int? picked = await showDurationPicker(
                      context,
                      current: settings.defaultDuration,
                      options: settings.durations,
                    );
                    if (picked == null || !context.mounted) return;
                    await context.read<AppState>().patchSettings(
                        (AppSettings current) => current.copyWith(defaultDuration: picked));
                  },
                ),
                const Divider(height: 1, color: Brand.border),
                SettingsRow(
                  leading: const Icon(Icons.straighten),
                  title: s.durationsLabel,
                  subtitle: settings.durations
                      .map((int minutes) => toDigits('$minutes', eastern: app.easternDigits))
                      .join(' · '),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionTitle(s.quietMode),
          WateeraCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: <Widget>[
                SettingsRow(
                  leading: const Icon(Icons.do_not_disturb_on_outlined),
                  title: s.quietMode,
                  subtitle: s.quietModeBody,
                  trailing: Switch(
                    value: settings.quietModeEnabled,
                    onChanged: (bool value) async {
                      await context.read<AppState>().patchSettings(
                          (AppSettings current) => current.copyWith(quietModeEnabled: value));
                      if (!context.mounted) return;
                      await context.read<AppState>().refreshQuietStatus();
                    },
                  ),
                ),
                if (settings.quietModeEnabled) ...<Widget>[
                  const Divider(height: 1, color: Brand.border),
                  SettingsRow(
                    leading: const Icon(Icons.info_outline),
                    title: _quietLabel(app.quietState.status, s),
                    subtitle: app.quietState.message,
                    trailing: app.quietState.status == QuietStatus.unsupported
                        ? null
                        : TextButton(
                            onPressed: () => context.read<AppState>().requestQuietAccess(),
                            child: Text(s.quietModeGrant, style: Brand.body(size: 13)),
                          ),
                  ),
                ],
                const Divider(height: 1, color: Brand.border),
                SettingsRow(
                  leading: const Icon(Icons.apps),
                  title: s.blockedAppsTitle,
                  subtitle: s.isArabic
                      ? '${toDigits('${app.blockedPackages.length}', eastern: app.easternDigits)} تطبيقات بتتقفل وقت الهدوء'
                      : '${app.blockedPackages.length} apps closed during quiet',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const BlockedAppsScreen()),
                  ),
                ),
                const Divider(height: 1, color: Brand.border),
                SettingsRow(
                  leading: const Icon(Icons.nightlight_outlined),
                  title: s.prayerLock,
                  subtitle: s.prayerLockBody,
                  trailing: Switch(
                    value: settings.prayerLockEnabled,
                    onChanged: (bool value) => context.read<AppState>().patchSettings(
                        (AppSettings current) => current.copyWith(prayerLockEnabled: value)),
                  ),
                ),
                if (settings.prayerLockEnabled) ...<Widget>[
                  const Divider(height: 1, color: Brand.border),
                  SettingsRow(
                    leading: const Icon(Icons.hourglass_bottom),
                    title: '${s.prayerLock} · ${toDigits('${settings.prayerLockMinutes}', eastern: app.easternDigits)} ${s.minutesShort}',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        IconButton(
                          onPressed: () => context.read<AppState>().patchSettings((AppSettings c) =>
                              c.copyWith(prayerLockMinutes: (c.prayerLockMinutes - 1).clamp(5, 10))),
                          tooltip: s.decreaseValue,
                          icon: const Icon(Icons.remove_circle_outline, size: 20),
                          color: Brand.textMuted,
                        ),
                        IconButton(
                          onPressed: () => context.read<AppState>().patchSettings((AppSettings c) =>
                              c.copyWith(prayerLockMinutes: (c.prayerLockMinutes + 1).clamp(5, 10))),
                          tooltip: s.increaseValue,
                          icon: const Icon(Icons.add_circle_outline, size: 20),
                          color: Brand.textMuted,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionTitle(s.language),
          WateeraCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: <Widget>[
                SettingsRow(
                  leading: const Icon(Icons.translate),
                  title: s.language,
                  trailing: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      selectedBackgroundColor: Brand.accentTint,
                      selectedForegroundColor: Brand.accent,
                      textStyle: Brand.body(size: 12.5),
                      side: const BorderSide(color: Brand.border),
                    ),
                    segments: <ButtonSegment<bool>>[
                      ButtonSegment<bool>(value: true, label: Text(s.arabicLabel)),
                      ButtonSegment<bool>(value: false, label: Text(s.englishLabel)),
                    ],
                    selected: <bool>{settings.arabic},
                    onSelectionChanged: (Set<bool> value) =>
                        context.read<AppState>().patchSettings(
                            (AppSettings current) => current.copyWith(arabic: value.first)),
                  ),
                ),
                const Divider(height: 1, color: Brand.border),
                SettingsRow(
                  leading: const Icon(Icons.pin_outlined),
                  title: s.digits,
                  trailing: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      selectedBackgroundColor: Brand.accentTint,
                      selectedForegroundColor: Brand.accent,
                      textStyle: Brand.body(size: 12.5),
                      side: const BorderSide(color: Brand.border),
                    ),
                    segments: <ButtonSegment<bool>>[
                      ButtonSegment<bool>(value: false, label: Text(s.westernDigits)),
                      ButtonSegment<bool>(value: true, label: Text(s.easternDigits)),
                    ],
                    selected: <bool>{settings.easternDigits},
                    onSelectionChanged: (Set<bool> value) =>
                        context.read<AppState>().patchSettings(
                            (AppSettings current) => current.copyWith(easternDigits: value.first)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SizedBox(height: 20),
          SectionTitle(s.about),
          WateeraCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: <Widget>[
                SettingsRow(
                  leading: const Icon(Icons.backup_outlined),
                  title: s.backup,
                  subtitle: s.backupBody,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const BackupScreen()),
                  ),
                ),
                const Divider(height: 1, color: Brand.border),
                SettingsRow(
                  leading: const Icon(Icons.favorite_outline),
                  title: s.about,
                  subtitle: s.aboutBody,
                ),
                const Divider(height: 1, color: Brand.border),
                SettingsRow(
                  leading: const Icon(Icons.lock_outline),
                  title: s.privacy,
                  subtitle: s.privacyBody,
                ),
                const Divider(height: 1, color: Brand.border),
                SettingsRow(
                  leading: const Icon(Icons.numbers),
                  title: s.version,
                  subtitleWidget: const _VersionLabel(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Column(
              children: <Widget>[
                const BrandMark(size: 44, padded: false),
                const SizedBox(height: 8),
                Text(s.endorsedBy, style: Brand.body(size: 11.5, color: Brand.textMuted)),
              ],
            ),
          ),
        ],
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

  String _quietLabel(QuietStatus status, AppStrings s) {
    switch (status) {
      case QuietStatus.unsupported:
        return s.quietUnsupported;
      case QuietStatus.needsAccess:
        return s.quietModeGrant;
      case QuietStatus.ready:
        return s.quietOn;
      case QuietStatus.active:
        return s.quietOn;
    }
  }
}

Future<Offset?> _askCoordinates(BuildContext context, AppStrings s) async {
  final TextEditingController lat = TextEditingController();
  final TextEditingController lon = TextEditingController();
  return showDialog<Offset>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      backgroundColor: Brand.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(s.customLocation, style: Brand.heading(size: 18, weight: 600)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: lat,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]')),
            ],
            decoration: InputDecoration(labelText: s.latitude, hintText: '31.2001'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: lon,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]')),
            ],
            decoration: InputDecoration(labelText: s.longitude, hintText: '29.9187'),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(s.cancel),
        ),
        TextButton(
          onPressed: () {
            final double? parsedLat = double.tryParse(lat.text.trim());
            final double? parsedLon = double.tryParse(lon.text.trim());
            if (parsedLat == null || parsedLon == null) {
              Navigator.of(dialogContext).pop();
              return;
            }
            if (parsedLat.abs() > 90 || parsedLon.abs() > 180) {
              Navigator.of(dialogContext).pop();
              return;
            }
            Navigator.of(dialogContext).pop(Offset(parsedLat, parsedLon));
          },
          child: Text(s.save),
        ),
      ],
    ),
  );
}

class _TravelDaysSheet extends StatelessWidget {
  const _TravelDaysSheet({required this.city});

  final City city;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SheetTitle(
          s.travelMode,
          subtitle: cityLabel(city, s),
        ),
        for (final int days in const <int>[3, 7, 14])
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: WateeraCard(
              onTap: () => Navigator.of(context).pop(days),
              child: Text(
                s.isArabic ? '$days أيام' : '$days days',
                style: Brand.body(size: 15),
              ),
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// الإصدار الحقيقي من الحزمة، مش رقم مكتوب بالإيد.
class _VersionLabel extends StatefulWidget {
  const _VersionLabel();

  @override
  State<_VersionLabel> createState() => _VersionLabelState();
}

class _VersionLabelState extends State<_VersionLabel> {
  String? _label;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    String label = kAppVersionFallback;
    try {
      final PackageInfo info = await PackageInfo.fromPlatform();
      final String build = info.buildNumber;
      label = build.isEmpty ? info.version : '${info.version} ($build)';
    } catch (_) {
      // في الاختبارات أو على منصة مش مدعومة بنرجع للرقم اللي في pubspec.
    }
    if (!mounted) return;
    setState(() => _label = label);
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _label ?? kAppVersionFallback,
      style: Brand.body(size: 12.5, color: Brand.textMuted),
    );
  }
}

/// صف «استخدم موقعي»: بيقرا موقع الجهاز ويحوّله لمدينة. لو فشل، بيقول للمستخدم
/// يختار بنفسه وبيسيبه على الإعدادات اللي كانت.
class UseMyLocationRow extends StatefulWidget {
  const UseMyLocationRow({super.key});

  @override
  State<UseMyLocationRow> createState() => _UseMyLocationRowState();
}

class _UseMyLocationRowState extends State<UseMyLocationRow> {
  bool _busy = false;

  Future<void> _locate() async {
    final AppStrings s = StringsScope.of(context);
    setState(() => _busy = true);
    final LocationResult result = await context.read<AppState>().useDeviceLocation();
    if (!mounted) return;
    setState(() => _busy = false);
    if (result.outcome == LocationOutcome.resolved) return;
    final String message = result.outcome == LocationOutcome.denied
        ? s.locationDenied
        : s.locationUnavailable;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    return SettingsRow(
      leading: const Icon(Icons.gps_fixed_outlined),
      title: s.useMyLocation,
      subtitle: s.useMyLocationBody,
      onTap: _busy ? null : _locate,
      trailing: _busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : null,
    );
  }
}
