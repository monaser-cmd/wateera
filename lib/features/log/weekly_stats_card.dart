import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/l10n.dart';
import '../../data/stats.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// إحصائية الأسبوع: ٧ أعمدة، وأحسن وقت في اليوم.
class WeeklyStatsCard extends StatelessWidget {
  const WeeklyStatsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    final AppState app = context.watch<AppState>();
    final WeeklyFocusStats stats = WeeklyFocusStats.compute(
      sessions: app.sessions,
      today: app.cityDate,
    );
    final int best = stats.bestDayMinutes;
    final int hours = stats.totalMinutes ~/ 60;
    final int minutes = stats.totalMinutes % 60;

    return WateeraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(s.thisWeek, style: Brand.heading(size: 15, weight: 600)),
              const Spacer(),
              Text(
                hours > 0
                    ? '${toDigits('$hours', eastern: app.easternDigits)} ${s.hoursShort} '
                        '${toDigits('$minutes', eastern: app.easternDigits)} ${s.minutesShort}'
                    : '${toDigits('$minutes', eastern: app.easternDigits)} ${s.minutesShort}',
                style: Brand.numbers(size: 13, color: Brand.accent),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 76,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                for (int index = 0; index < stats.days.length; index++)
                  Expanded(
                    child: _DayBar(
                      day: stats.days[index],
                      minutes: stats.minutesByDay[index],
                      maxMinutes: best,
                      isToday: index == stats.days.length - 1,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            stats.isEmpty
                ? s.weekEmpty
                : (stats.bestWindow == null
                    ? s.weekFlat
                    : '${s.bestTime} ${s.isArabic ? stats.bestWindow!.labelAr() : stats.bestWindow!.labelEn()}'),
            style: Brand.body(size: 12.5, color: Brand.textMuted),
          ),
        ],
      ),
    );
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.day,
    required this.minutes,
    required this.maxMinutes,
    required this.isToday,
  });

  final DateTime day;
  final int minutes;
  final int maxMinutes;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final AppState app = context.watch<AppState>();
    final double ratio = maxMinutes == 0 ? 0 : (minutes / maxMinutes).clamp(0.0, 1.0);
    final double height = 8 + (ratio * 44);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        Container(
          width: 14,
          height: height,
          decoration: BoxDecoration(
            color: minutes == 0
                ? Brand.surfaceSoft.withValues(alpha: 0.55)
                : (isToday ? Brand.accent : Brand.accentSoft),
            borderRadius: BorderRadius.circular(7),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          toDigits('${day.day}', eastern: app.easternDigits),
          style: Brand.numbers(
            size: 10.5,
            color: isToday ? Brand.accent : Brand.textMuted,
            weight: isToday ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
