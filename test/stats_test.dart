import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/stats.dart';

FocusSession _session(DateTime start, int minutes, {bool completed = true}) => FocusSession(
      id: 's-${start.microsecondsSinceEpoch}',
      startedAt: start,
      endedAt: start.add(Duration(minutes: minutes)),
      plannedMinutes: minutes,
      actualSeconds: minutes * 60,
      completed: completed,
      stoppedByAdhan: false,
    );

void main() {
  test('الأسبوع بيجمع دقايق آخر ٧ أيام بس', () {
    final DateTime today = DateTime(2026, 12, 10, 20);
    final WeeklyFocusStats stats = WeeklyFocusStats.compute(
      sessions: <FocusSession>[
        _session(DateTime(2026, 12, 10, 9), 25),
        _session(DateTime(2026, 12, 9, 10), 45),
        _session(DateTime(2026, 11, 1, 10), 90), // قديم، برّه الأسبوع
      ],
      today: today,
    );

    expect(stats.totalMinutes, 70);
    expect(stats.totalSessions, 2);
    expect(stats.minutesByDay.last, 25);
    expect(stats.minutesByDay[5], 45);
  });

  test('أحسن وقت بيتحدد من مجموع الدقايق', () {
    final DateTime today = DateTime(2026, 12, 10, 22);
    final WeeklyFocusStats stats = WeeklyFocusStats.compute(
      sessions: <FocusSession>[
        _session(DateTime(2026, 12, 10, 6), 25),
        _session(DateTime(2026, 12, 9, 7), 25),
        _session(DateTime(2026, 12, 8, 21), 90),
      ],
      today: today,
    );

    expect(stats.bestWindow, FocusWindow.night);
  });

  test('أسبوع فاضي مفيش فيه أحسن وقت', () {
    final WeeklyFocusStats stats = WeeklyFocusStats.compute(
      sessions: const <FocusSession>[],
      today: DateTime(2026, 12, 10, 12),
    );
    expect(stats.isEmpty, isTrue);
    expect(stats.bestWindow, isNull);
  });
}
