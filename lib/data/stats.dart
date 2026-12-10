import '../core/format.dart';
import 'models.dart';

enum FocusWindow { morning, midday, evening, night }

extension FocusWindowLabel on FocusWindow {
  String labelAr() {
    switch (this) {
      case FocusWindow.morning:
        return 'الصبح';
      case FocusWindow.midday:
        return 'الضهر';
      case FocusWindow.evening:
        return 'العصر';
      case FocusWindow.night:
        return 'بالليل';
    }
  }

  String labelEn() {
    switch (this) {
      case FocusWindow.morning:
        return 'mornings';
      case FocusWindow.midday:
        return 'midday';
      case FocusWindow.evening:
        return 'afternoons';
      case FocusWindow.night:
        return 'nights';
    }
  }

}

/// النافذة اللي الساعة دي بتقع فيها.
FocusWindow focusWindowForHour(int hour) {
  if (hour >= 5 && hour < 11) return FocusWindow.morning;
  if (hour >= 11 && hour < 16) return FocusWindow.midday;
  if (hour >= 16 && hour < 20) return FocusWindow.evening;
  return FocusWindow.night;
}

/// إحصائية الأسبوع: ساعات التركيز في آخر ٧ أيام، وأحسن وقت في اليوم.
class WeeklyFocusStats {
  const WeeklyFocusStats({
    required this.days,
    required this.minutesByDay,
    required this.totalMinutes,
    required this.totalSessions,
    required this.completedSessions,
    required this.bestWindow,
  });

  final List<DateTime> days;
  final List<int> minutesByDay;
  final int totalMinutes;
  final int totalSessions;
  final int completedSessions;
  final FocusWindow? bestWindow;

  int get bestDayMinutes =>
      minutesByDay.isEmpty ? 0 : minutesByDay.reduce((int a, int b) => a > b ? a : b);

  bool get isEmpty => totalMinutes == 0;

  /// آخر ٧ أيام لحد [today]، بالدقايق والجلسات.
  factory WeeklyFocusStats.compute({
    required List<FocusSession> sessions,
    required DateTime today,
  }) {
    final DateTime base = DateTime(today.year, today.month, today.day);
    final List<DateTime> days = List<DateTime>.generate(
      7,
      (int index) => base.subtract(Duration(days: 6 - index)),
    );
    final List<String> keys = days.map(dayKey).toList(growable: false);
    final List<int> minutes = List<int>.filled(7, 0);
    final Map<FocusWindow, int> byWindow = <FocusWindow, int>{};

    int totalMinutes = 0;
    int totalSessions = 0;
    int completed = 0;

    for (final FocusSession session in sessions) {
      final DateTime local = session.startedAt.toLocal();
      final int index = keys.indexOf(dayKey(local));
      if (index < 0) continue;
      final int sessionMinutes = (session.actualSeconds / 60).round();
      minutes[index] += sessionMinutes;
      totalMinutes += sessionMinutes;
      totalSessions += 1;
      if (session.completed) completed += 1;
      final FocusWindow window = focusWindowForHour(local.hour);
      byWindow[window] = (byWindow[window] ?? 0) + sessionMinutes;
    }

    FocusWindow? best;
    int bestMinutes = 0;
    byWindow.forEach((FocusWindow window, int value) {
      if (value > bestMinutes) {
        bestMinutes = value;
        best = window;
      }
    });

    return WeeklyFocusStats(
      days: days,
      minutesByDay: minutes,
      totalMinutes: totalMinutes,
      totalSessions: totalSessions,
      completedSessions: completed,
      bestWindow: bestMinutes == 0 ? null : best,
    );
  }
}
