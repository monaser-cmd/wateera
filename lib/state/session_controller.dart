import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/models.dart';
import 'app_state.dart';

enum SessionPhase { idle, running, paused, prayerBreak, finished }

/// منطق جلسة التركيز. العدّاد مبني على وقت مطلق، فالساعة بتفضل مظبوطة
/// حتى لو التطبيق اتقفل أو رجع من الخلفية.
class SessionController extends ChangeNotifier {
  SessionController({required this.app, bool autoTick = true}) {
    if (autoTick) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    }
  }

  final AppState app;

  Timer? _timer;

  SessionPhase _phase = SessionPhase.idle;
  int _plannedMinutes = 25;
  int _remainingSeconds = 0;
  int _elapsedSeconds = 0;
  DateTime? _startedAt;
  DateTime? _endsAt;
  PrayerKey? _breakPrayer;
  bool _completed = false;
  bool _stoppedByAdhan = false;
  String? _taskId;

  SessionPhase get phase => _phase;
  int get plannedMinutes => _plannedMinutes;
  int get remainingSeconds => _remainingSeconds;
  int get elapsedSeconds => _elapsedSeconds;
  PrayerKey? get breakPrayer => _breakPrayer;
  bool get isActive => _phase == SessionPhase.running ||
      _phase == SessionPhase.paused ||
      _phase == SessionPhase.prayerBreak;
  bool get completed => _completed;
  bool get stoppedByAdhan => _stoppedByAdhan;

  /// المهمة اللي الجلسة دي بتشتغل عليها، لو المستخدم بدأها من مهمة.
  String? get taskId => _taskId;

  double get progress {
    final int total = _plannedMinutes * 60;
    if (total == 0) return 0;
    return ((total - _remainingSeconds) / total).clamp(0.0, 1.0);
  }

  void start(int minutes, {String? taskId}) {
    _plannedMinutes = minutes;
    _taskId = taskId;
    _remainingSeconds = minutes * 60;
    _elapsedSeconds = 0;
    _startedAt = app.now;
    _endsAt = app.now.add(Duration(minutes: minutes));
    _breakPrayer = null;
    _completed = false;
    _stoppedByAdhan = false;
    _phase = SessionPhase.running;
    notifyListeners();
  }

  void pause() {
    if (_phase != SessionPhase.running) return;
    _remainingSeconds = _secondsLeft();
    _endsAt = null;
    _phase = SessionPhase.paused;
    notifyListeners();
  }

  void resume() {
    if (_phase != SessionPhase.paused && _phase != SessionPhase.prayerBreak) return;
    _endsAt = app.now.add(Duration(seconds: _remainingSeconds));
    _breakPrayer = null;
    _phase = SessionPhase.running;
    notifyListeners();
  }

  /// الأذان: الجلسة بتتوقف في مكانها، وبترجع من نفس اللحظة بعد الصلاة.
  void onPrayerArrival(PrayerKey prayer) {
    if (_phase != SessionPhase.running) return;
    _remainingSeconds = _secondsLeft();
    _endsAt = null;
    _breakPrayer = prayer;
    _stoppedByAdhan = true;
    _phase = SessionPhase.prayerBreak;
    notifyListeners();
  }

  void end() {
    if (!isActive) return;
    _finish(completed: false);
  }

  void dismissFinished() {
    _phase = SessionPhase.idle;
    _remainingSeconds = 0;
    _elapsedSeconds = 0;
    _breakPrayer = null;
    _stoppedByAdhan = false;
    _taskId = null;
    notifyListeners();
  }

  int _secondsLeft() {
    final DateTime? endsAt = _endsAt;
    if (endsAt == null) return _remainingSeconds;
    final int left = endsAt.difference(app.now).inSeconds;
    return left < 0 ? 0 : left;
  }

  void tick() {
    if (_phase == SessionPhase.running) {
      final int left = _secondsLeft();
      _elapsedSeconds = _plannedMinutes * 60 - left;
      if (left <= 0) {
        _remainingSeconds = 0;
        _finish(completed: true);
        return;
      }
      if (left != _remainingSeconds) {
        _remainingSeconds = left;
        notifyListeners();
      }
    }
  }

  void _finish({required bool completed}) {
    final int plannedSeconds = _plannedMinutes * 60;
    final int actual = completed ? plannedSeconds : (_elapsedSeconds.clamp(0, plannedSeconds));
    _completed = completed;
    _phase = SessionPhase.finished;
    _remainingSeconds = completed ? 0 : _remainingSeconds;
    _endsAt = null;
    if (_startedAt != null && actual > 0) {
      app.addSession(FocusSession(
        id: 'session-${DateTime.now().microsecondsSinceEpoch}',
        startedAt: _startedAt!,
        endedAt: app.now,
        plannedMinutes: _plannedMinutes,
        actualSeconds: actual,
        completed: completed,
        stoppedByAdhan: _stoppedByAdhan,
        taskId: _taskId,
      ));
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
