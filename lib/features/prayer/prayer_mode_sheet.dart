import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/l10n.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// وضع الوقفة: وقفة هادية 5-10 دقايق بعد الأذان، وفي زر طارئ دايمًا موجود.
/// مش قفل نظام: شاشة بعدّاد بس، والمستخدم يقدر يخرج منها في أي وقت.
Future<void> showPrayerModeSheet(BuildContext context, {required PrayerKey prayer}) {
  return showWateeraSheet<void>(
    context: context,
    child: PrayerModeSheet(prayer: prayer),
  );
}

class PrayerModeSheet extends StatefulWidget {
  const PrayerModeSheet({super.key, required this.prayer});

  final PrayerKey prayer;

  @override
  State<PrayerModeSheet> createState() => _PrayerModeSheetState();
}

class _PrayerModeSheetState extends State<PrayerModeSheet> {
  Timer? _timer;
  late int _remaining;

  @override
  void initState() {
    super.initState();
    final AppState app = context.read<AppState>();
    _remaining = app.settings.prayerLockMinutes * 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) return;
      setState(() => _remaining -= 1);
      if (_remaining <= 0) {
        timer.cancel();
        Navigator.of(context).maybePop();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    final AppState app = context.watch<AppState>();
    final int shown = _remaining < 0 ? 0 : _remaining;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 42,
            height: 4,
            margin: const EdgeInsets.only(bottom: 22),
            decoration: BoxDecoration(
              color: Brand.surfaceSoft,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          Text(widget.prayer.label(s), style: Brand.heading(size: 28)),
          const SizedBox(height: 10),
          Text(
            s.prayerModeBody,
            style: Brand.body(size: 14, color: Brand.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 26),
          Text(
            countdown(shown, eastern: app.easternDigits),
            style: Brand.numbers(size: 44, weight: FontWeight.w600, color: Brand.accent),
          ),
          const SizedBox(height: 26),
          OutlinedButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: Text(s.emergency),
          ),
        ],
      ),
    );
  }
}
