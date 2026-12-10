import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/l10n.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'weekly_stats_card.dart';

class LogScreen extends StatefulWidget {
  const LogScreen({super.key});

  @override
  State<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends State<LogScreen> {
  int? _year;
  int? _month;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    final AppState app = context.watch<AppState>();
    final DateTime today = app.cityDate;
    final int year = _year ?? today.year;
    final int month = _month ?? today.month;

    final Map<String, int> activity = app.monthActivity(year, month);
    final int sessions = app.sessionsInMonth(year, month);
    final int minutes = app.minutesInMonth(year, month);
    final int best = activity.values.isEmpty
        ? 0
        : activity.values.reduce((int a, int b) => a > b ? a : b);

    final DateTime first = DateTime(year, month, 1);
    final int daysInMonth = DateTime(year, month + 1, 0).day;
    final int leading = first.weekday - 1;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: <Widget>[
          Text(s.yourRhythm, style: Brand.heading(size: 28)),
          const SizedBox(height: 14),
          const WeeklyStatsCard(),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              IconButton(
                onPressed: () => _shift(-1, year, month),
                tooltip: s.previousMonth,
                icon: const Icon(Icons.arrow_back_ios_new, size: 16),
                color: Brand.textMuted,
              ),
              Expanded(
                child: Text(
                  '${monthName(month, s)} ${toDigits('$year', eastern: app.easternDigits)}',
                  textAlign: TextAlign.center,
                  style: Brand.heading(size: 17, weight: 600),
                ),
              ),
              IconButton(
                onPressed: () => _shift(1, year, month),
                tooltip: s.nextMonth,
                icon: const Icon(Icons.arrow_forward_ios, size: 16),
                color: Brand.textMuted,
              ),
            ],
          ),
          const SizedBox(height: 8),
          WateeraCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: <Widget>[
                StatTile(value: toDigits('$sessions', eastern: app.easternDigits), label: s.sessionsCount),
                StatTile(value: toDigits('$minutes', eastern: app.easternDigits), label: s.totalMinutes),
                StatTile(value: toDigits('$best', eastern: app.easternDigits), label: s.bestDay),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (sessions == 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(s.noSessionsMonth, style: Brand.body(size: 13.5, color: Brand.textMuted)),
            ),
          _MonthGrid(
            year: year,
            month: month,
            daysInMonth: daysInMonth,
            leading: leading,
            activity: activity,
            strings: s,
            eastern: app.easternDigits,
            today: today,
            onTapDay: (DateTime day) => _showDay(context, app, s, day),
          ),
        ],
      ),
    );
  }

  void _shift(int delta, int year, int month) {
    final DateTime next = DateTime(year, month + delta, 1);
    setState(() {
      _year = next.year;
      _month = next.month;
    });
  }

  Future<void> _showDay(BuildContext context, AppState app, AppStrings s, DateTime day) async {
    final List<FocusSession> sessions = app.sessionsForDay(day);
    await showWateeraSheet<void>(
      context: context,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SheetTitle(
            '${weekdayName(day, s)} ${toDigits('${day.day}', eastern: app.easternDigits)} ${monthName(day.month, s)}',
            subtitle: hijriDate(day, s, eastern: app.easternDigits, offsetDays: app.settings.hijriOffsetDays),
          ),
          if (sessions.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
              child: Text(s.noSessionsToday, style: Brand.body(size: 14, color: Brand.textMuted)),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
              child: Column(
                children: <Widget>[
                  for (final FocusSession session in sessions)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: session.completed ? Brand.accentSoft : Brand.surfaceSoft,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            clockTime(session.startedAt.toLocal(), eastern: app.easternDigits, s: s),
                            style: Brand.numbers(size: 13.5),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${toDigits('${(session.actualSeconds / 60).round()}', eastern: app.easternDigits)} ${s.minutesShort}'
                              '${session.stoppedByAdhan ? ' · ${s.stoppedByAdhan}' : ''}',
                              style: Brand.body(size: 13, color: Brand.textMuted),
                            ),
                          ),
                          Text(
                            session.completed ? s.completed : s.partial,
                            style: Brand.body(
                              size: 12,
                              color: session.completed ? Brand.accent : Brand.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.year,
    required this.month,
    required this.daysInMonth,
    required this.leading,
    required this.activity,
    required this.strings,
    required this.eastern,
    required this.today,
    required this.onTapDay,
  });

  final int year;
  final int month;
  final int daysInMonth;
  final int leading;
  final Map<String, int> activity;
  final AppStrings strings;
  final bool eastern;
  final DateTime today;
  final ValueChanged<DateTime> onTapDay;

  @override
  Widget build(BuildContext context) {
    const List<String> arShort = <String>['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'];
    const List<String> enShort = <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final List<String> labels = strings.isArabic ? arShort : enShort;
    final int cells = leading + daysInMonth;
    final int rows = (cells / 7).ceil();

    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            for (final String label in labels)
              Expanded(
                child: Center(
                  child: Text(label, style: Brand.body(size: 11.5, color: Brand.textMuted)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (int row = 0; row < rows; row++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: <Widget>[
                for (int col = 0; col < 7; col++)
                  Expanded(
                    child: Builder(
                      builder: (BuildContext context) {
                        final int index = row * 7 + col;
                        final int dayNumber = index - leading + 1;
                        if (dayNumber < 1 || dayNumber > daysInMonth) {
                          return const SizedBox(height: 44);
                        }
                        final DateTime day = DateTime(year, month, dayNumber);
                        final int count = activity[dayKey(day)] ?? 0;
                        final bool isToday = day.year == today.year &&
                            day.month == today.month &&
                            day.day == today.day;
                        return _DayCell(
                          day: dayNumber,
                          count: count,
                          isToday: isToday,
                          eastern: eastern,
                          onTap: () => onTapDay(day),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.count,
    required this.isToday,
    required this.eastern,
    required this.onTap,
  });

  final int day;
  final int count;
  final bool isToday;
  final bool eastern;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool has = count > 0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 44,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: has ? Brand.accentSoft.withValues(alpha: 0.16) : Colors.transparent,
                border: isToday ? Border.all(color: Brand.accent, width: 1.2) : null,
              ),
              child: Text(
                toDigits('$day', eastern: eastern),
                style: Brand.numbers(
                  size: 12.5,
                  weight: has ? FontWeight.w700 : FontWeight.w400,
                  color: has ? Brand.textPrimary : Brand.textMuted,
                ),
              ),
            ),
            const SizedBox(height: 3),
            if (has)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  for (int i = 0; i < (count > 3 ? 3 : count); i++)
                    Container(
                      width: 4,
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Brand.accentSoft,
                      ),
                    ),
                ],
              )
            else
              const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}
