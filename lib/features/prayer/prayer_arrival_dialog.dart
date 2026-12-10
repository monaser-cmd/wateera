import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/l10n.dart';
import '../../data/models.dart';
import '../../services/prayer_engine.dart';
import '../../state/app_state.dart';
import 'prayer_mode_sheet.dart';

/// الأذان: التطبيق بيقول للمستخدم إن الوقت دخل، بهدوء، ومرة واحدة.
Future<void> showPrayerArrivalDialog(
  BuildContext context, {
  required PrayerMoment moment,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext dialogContext) {
      final AppStrings s = StringsScope.of(dialogContext);
      final AppState app = dialogContext.read<AppState>();
      return AlertDialog(
        backgroundColor: Brand.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: <Widget>[
            Text(moment.prayer.label(s), style: Brand.heading(size: 22)),
            const Spacer(),
            Text(
              clockTime(moment.cityTime, eastern: app.easternDigits, s: s),
              style: Brand.numbers(size: 16, color: Brand.accentSoft),
            ),
          ],
        ),
        content: Text(
          s.prayerTimeReached,
          style: Brand.body(size: 14, color: Brand.textMuted),
        ),
        actions: <Widget>[
          if (app.settings.prayerLockEnabled)
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                showPrayerModeSheet(context, prayer: moment.prayer);
              },
              child: Text(s.prayerMode),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(s.done),
          ),
        ],
      );
    },
  );
}
