import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../data/models.dart';
import '../data/store.dart';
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
  DateTime? _lastSeenAt;
  DateTime? _lastPersistAt;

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

  /// بنحفظ الجلسة الشغالة على الجهاز عشان لو النظام قتل التطبيق
  /// المستخدم يلاقي جلسته راجعة، مش ضايعة.
  void _persist() {
    final DateTime? startedAt = _startedAt;
    if (startedAt == null || !isActive) return;
    _lastPersistAt = app.now;
    unawaited(app.store.write(
      StoreKeys.runningSession,
      jsonEncode(<String, dynamic>{
        'startedAt': startedAt.toIso8601String(),
        'endsAt': _endsAt?.toIso8601String(),
        'plannedMinutes': _plannedMinutes,
        'remainingSeconds': _remainingSeconds,
        'lastSeenAt': (_lastSeenAt ?? startedAt).toIso8601String(),
        'taskId': _taskId,
        'phase': _phase.name,
        'stoppedByAdhan': _stoppedByAdhan,
      }),
    ));
  }

  void _clearPersisted() {
    unawaited(app.store.write(StoreKeys.runningSession, ''));
  }

  /// بتتنادى مرة واحدة عند فتح التطبيق. لو الجلسة لسه في وقتها بترجع شغالة
  /// بالوقت الباقي الحقيقي، ولو وقتها خلص والتطبيق كان مقفول بتتسجل بالوقت
  /// اللي عندنا دليل إن التطبيق كان شغال فيه بس، وعمرها ما بتتسجل مكتملة.
  Future<void> restoreRunning() async {
    final String? raw = await app.store.read(StoreKeys.runningSession);
    if (raw == null || raw.isEmpty) return;
    Map<String, dynamic> data;
    try {
      data = jsonDecode(raw) as Map<String, dynamic>;
    } on Object {
      _clearPersisted();
      return;
    }
    final DateTime? startedAt = DateTime.tryParse('${data['startedAt']}');
    final int planned = (data['plannedMinutes'] as num?)?.toInt() ?? 0;
    if (startedAt == null || planned <= 0) {
      _clearPersisted();
      return;
    }
    final DateTime? endsAt = DateTime.tryParse('${data['endsAt']}');
    final String phase = '${data['phase']}';
    final DateTime now = app.now;
    _startedAt = startedAt;
    _plannedMinutes = planned;
    _taskId = data['taskId'] as String?;
    _stoppedByAdhan = data['stoppedByAdhan'] == true;
    _completed = false;

    if (endsAt != null && now.isBefore(endsAt)) {
      _phase = SessionPhase.running;
      _endsAt = endsAt;
      _remainingSeconds = endsAt.difference(now).inSeconds;
      _elapsedSeconds = planned * 60 - _remainingSeconds;
      _lastSeenAt = now;
      _persist();
      notifyListeners();
      return;
    }
    if (phase == SessionPhase.paused.name || phase == SessionPhase.prayerBreak.name) {
      _phase = phase == SessionPhase.paused.name ? SessionPhase.paused : SessionPhase.prayerBreak;
      _endsAt = null;
      _remainingSeconds = (data['remainingSeconds'] as num?)?.toInt() ?? planned * 60;
      _elapsedSeconds = planned * 60 - _remainingSeconds;
      _persist();
      notifyListeners();
      return;
    }

    // وقت الجلسة خلص والتطبيق كان مقفول. الوقت الوحيد اللي عندنا دليل عليه
    // هو آخر لحظة شفنا فيها التطبيق شغال.
    final DateTime? lastSeen = DateTime.tryParse('${data['lastSeenAt']}');
    final int attested = lastSeen == null
        ? 0
        : math.min(lastSeen.difference(startedAt).inSeconds, planned * 60);
    _clearPersisted();
    _phase = SessionPhase.idle;
    _startedAt = null;
    _endsAt = null;
    _remainingSeconds = 0;
    _elapsedSeconds = 0;
    _taskId = null;
    _stoppedByAdhan = false;
    if (attested > 0) {
      await app.addSession(FocusSession(
        id: 'session-${now.microsecondsSinceEpoch}',
        startedAt: startedAt,
        endedAt: lastSeen ?? startedAt,
        plannedMinutes: planned,
        actualSeconds: attested,
        completed: false,
      ));
    }
    notifyListeners();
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
    _lastSeenAt = app.now;
    _persist();
    notifyListeners();
  }

  void pause() {
    if (_phase != SessionPhase.running) return;
    _remainingSeconds = _secondsLeft();
    _endsAt = null;
    _phase = SessionPhase.paused;
    _persist();
    notifyListeners();
  }

  void resume() {
    if (_phase != SessionPhase.paused && _phase != SessionPhase.prayerBreak) return;
    _endsAt = app.now.add(Duration(seconds: _remainingSeconds));
    _breakPrayer = null;
    _phase = SessionPhase.running;
    _lastSeenAt = app.now;
    _persist();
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
      final DateTime now = app.now;
      final DateTime? lastPersist = _lastPersistAt;
      if (lastPersist == null || now.difference(lastPersist).inSeconds >= 30) {
        _lastSeenAt = now;
        _persist();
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
    _clearPersisted();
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
