import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/l10n.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'session_screen.dart';

/// بتفتح الجلسة الشغالة زي ما هي. مفيش بدء جلسة جديدة فوق جلسة شغالة،
/// وإلا الجلسة الأولى بتضيع من غير ما تتسجل.
Future<void> reopenRunningSession(BuildContext context) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const SessionScreen()),
  );
}

/// اختيار الطول ثم بدء الجلسة. نفس المسار من شاشة اليوم ومن أي مكان تاني.
Future<void> openSessionFlow(BuildContext context, {int? minutes, String? taskId}) async {
  final AppState app = context.read<AppState>();
  if (app.session.isActive) {
    await reopenRunningSession(context);
    return;
  }
  int? chosen = minutes;
  chosen ??= await showWateeraSheet<int>(
    context: context,
    child: const _DurationSheet(),
  );
  if (chosen == null || !context.mounted) return;
  HapticFeedback.lightImpact().catchError((Object _) {});
  app.session.start(chosen, taskId: taskId);
  if (app.settings.quietModeEnabled && app.blockedPackages.isNotEmpty) {
    await app.startQuiet(app.blockedPackages);
  }
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const SessionScreen()),
  );
}

class _DurationSheet extends StatelessWidget {
  const _DurationSheet();

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    final AppState app = context.watch<AppState>();
    final Duration left = app.plan.untilNextPrayer;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SheetTitle(
          s.sessionLength,
          subtitle: '${s.untilPrayer} ${durationPhrase(left, s)} ${s.isArabic ? 'على ${app.plan.nextPrayer.prayer.label(s)}' : 'to ${app.plan.nextPrayer.prayer.label(s)}'}',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: <Widget>[
              for (final int minutes in app.settings.durations)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: WateeraCard(
                    onTap: () => Navigator.of(context).pop(minutes),
                    child: Row(
                      children: <Widget>[
                        Text(
                          toDigits('$minutes', eastern: app.easternDigits),
                          style: Brand.numbers(size: 26, weight: FontWeight.w700, color: Brand.accent),
                        ),
                        const SizedBox(width: 8),
                        Text(s.minutesShort, style: Brand.body(size: 14, color: Brand.textMuted)),
                        const Spacer(),
                        if (minutes == app.settings.defaultDuration)
                          Tag(s.isArabic ? 'الافتراضي' : 'default'),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
          child: Text(
            s.sessionStopsAtAdhan,
            style: Brand.body(size: 12.5, color: Brand.textMuted),
          ),
        ),
      ],
    );
  }
}
