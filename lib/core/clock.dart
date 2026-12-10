/// ساعة قابلة للاستبدال في الاختبارات.
abstract class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// ساعة ثابتة، تُستعمل في الاختبارات وفي لقطات الشاشة.
class FixedClock implements Clock {
  FixedClock(this._now);

  DateTime _now;

  set value(DateTime value) => _now = value;

  @override
  DateTime now() => _now;
}
