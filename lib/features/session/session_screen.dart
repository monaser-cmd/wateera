import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/l10n.dart';
import '../../data/models.dart';
import '../../services/prayer_engine.dart';
import '../../services/quiet_mode.dart';
import '../../state/app_state.dart';
import '../../widgets/motion.dart';
import '../../state/session_controller.dart';
import '../prayer/prayer_mode_sheet.dart';

class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key});

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  SessionController? _session;
  SessionPhase? _lastPhase;
  bool _wakelockOn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _bind(context.read<AppState>().session);
    });
  }

  void _bind(SessionController session) {
    _session = session;
    _lastPhase = session.phase;
    session.addListener(_onSessionChanged);
    _syncWakelock(session);
  }

  /// الشاشة تفضل صاحية طول ما فيه جلسة شغّالة، وتتساب لما الجلسة تخلص.
  void _syncWakelock(SessionController session) {
    final bool keepAwake = session.phase == SessionPhase.running ||
        session.phase == SessionPhase.paused ||
        session.phase == SessionPhase.prayerBreak;
    if (keepAwake == _wakelockOn) return; // العدّاد بينده كل ثانية
    _wakelockOn = keepAwake;
    if (keepAwake) {
      WakelockPlus.enable().catchError((Object _) {});
    } else {
      WakelockPlus.disable().catchError((Object _) {});
    }
  }

  void _onSessionChanged() {
    final SessionController? session = _session;
    if (session == null) return;
    _syncWakelock(session);
    if (_lastPhase != SessionPhase.finished && session.phase == SessionPhase.finished) {
      HapticFeedback.mediumImpact().catchError((Object _) {});
    }
    _lastPhase = session.phase;
  }

  @override
  void dispose() {
    _session?.removeListener(_onSessionChanged);
    if (_wakelockOn) {
      _wakelockOn = false;
      WakelockPlus.disable().catchError((Object _) {});
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppState app = context.watch<AppState>();
    final AppStrings s = StringsScope.of(context);
    final SessionController session = app.session;
    final DayPlan plan = app.plan;

    return GlowScaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: session,
          builder: (BuildContext context, Widget? _) {
            if (session.phase == SessionPhase.finished) {
              return _FinishedView(
                app: app,
                strings: s,
                completed: session.completed,
                minutes: (session.elapsedSeconds / 60).round(),
              );
            }
            if (session.phase == SessionPhase.prayerBreak) {
              return _PrayerBreakView(
                app: app,
                strings: s,
                prayer: session.breakPrayer ?? plan.nextPrayer.prayer,
                remaining: session.remainingSeconds,
              );
            }
            return _RunningView(
              app: app,
              strings: s,
              plan: plan,
              session: session,
            );
          },
        ),
      ),
    );
  }
}

class _RunningView extends StatelessWidget {
  const _RunningView({
    required this.app,
    required this.strings,
    required this.plan,
    required this.session,
  });

  final AppState app;
  final AppStrings strings;
  final DayPlan plan;
  final SessionController session;

  String? get taskTitle {
    final String? id = session.taskId;
    if (id == null) return null;
    return app.taskById(id)?.title;
  }

  @override
  Widget build(BuildContext context) {
    final PrayerMoment next = plan.nextPrayer;
    final bool paused = session.phase == SessionPhase.paused;
    final Duration left = plan.untilNextPrayer;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      child: Column(
        children: <Widget>[
          if (taskTitle != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '${strings.workingOn} $taskTitle',
                style: Brand.body(size: 13, color: Brand.accentSoft),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          Text(
            '${strings.untilPrayer} ${durationPhrase(left, strings)} ${strings.isArabic ? 'على ${next.prayer.label(strings)}' : 'to ${next.prayer.label(strings)}'}',
            style: Brand.body(size: 14, color: Brand.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            '${minutesPhrase(session.plannedMinutes, strings)} ${strings.focusWord}',
            style: Brand.heading(size: 17, weight: 600),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          GlowPulse(
            radius: 72,
            cornerRadius: 130,
            minOpacity: paused ? 0.06 : 0.10,
            maxOpacity: paused ? 0.06 : 0.26,
            child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 250, minHeight: 250),
            child: CustomPaint(
              painter: _RingPainter(progress: session.progress, paused: paused),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      countdown(session.remainingSeconds, eastern: app.easternDigits),
                      style: Brand.numbers(
                        size: 46,
                        weight: FontWeight.w600,
                        color: paused ? Brand.textMuted : Brand.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      paused ? strings.sessionPaused : strings.sessionRunning,
                      style: Brand.body(size: 13, color: Brand.textMuted),
                    ),
                  ],
                ),
              ),
            ),
          ),
          ),
          const Spacer(),
          if (app.settings.quietModeEnabled)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    app.quietState.status == QuietStatus.active
                        ? Icons.do_not_disturb_on
                        : Icons.do_not_disturb_on_outlined,
                    size: 16,
                    color: Brand.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    app.quietState.status == QuietStatus.active
                        ? strings.quietOn
                        : strings.quietUnsupported,
                    style: Brand.body(size: 12, color: Brand.textMuted),
                  ),
                ],
              ),
            ),
          FilledButton(
            onPressed: () {
              HapticFeedback.lightImpact().catchError((Object _) {});
              paused ? session.resume() : session.pause();
            },
            child: Text(paused ? strings.resume : strings.pause),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () {
              HapticFeedback.lightImpact().catchError((Object _) {});
              session.end();
            },
            child: Text(strings.endSession, style: Brand.body(size: 14, color: Brand.textMuted)),
          ),
        ],
      ),
    );
  }
}

class _PrayerBreakView extends StatelessWidget {
  const _PrayerBreakView({
    required this.app,
    required this.strings,
    required this.prayer,
    required this.remaining,
  });

  final AppState app;
  final AppStrings strings;
  final PrayerKey prayer;
  final int remaining;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Brand.accent,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  prayer.label(strings),
                  style: Brand.heading(size: 26, color: Brand.background),
                ),
                const SizedBox(height: 10),
                Text(
                  strings.adhanStopped,
                  style: Brand.body(size: 14.5, color: Brand.background.withValues(alpha: 0.9)),
                ),
                const SizedBox(height: 16),
                Text(
                  '${strings.sessionMinutesLeft} ${minutesPhrase((remaining / 60).ceil(), strings)}',
                  style: Brand.body(size: 12.5, color: Brand.accentSoft),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (app.settings.prayerLockEnabled)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OutlinedButton.icon(
                onPressed: () => showPrayerModeSheet(context, prayer: prayer),
                icon: const Icon(Icons.nightlight_outlined, size: 18),
                label: Text(strings.prayerMode),
              ),
            ),
          FilledButton(
            onPressed: app.session.resume,
            child: Text(strings.continueWhereYouLeft),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () {
              HapticFeedback.lightImpact().catchError((Object _) {});
              app.session.end();
            },
            child: Text(strings.endSession, style: Brand.body(size: 14, color: Brand.textMuted)),
          ),
        ],
      ),
    );
  }
}

class _FinishedView extends StatelessWidget {
  const _FinishedView({
    required this.app,
    required this.strings,
    required this.completed,
    required this.minutes,
  });

  final AppState app;
  final AppStrings strings;
  final bool completed;
  final int minutes;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      child: Column(
        children: <Widget>[
          const Spacer(),
          SizedBox(
            height: 96,
            child: CustomPaint(
              painter: _GoldLinePainter(),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            completed ? strings.sessionDoneTitle : strings.sessionStoppedTitle,
            style: Brand.heading(size: 24),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            '${toDigits('$minutes', eastern: app.easternDigits)} ${strings.minutesShort}',
            style: Brand.numbers(size: 16, color: Brand.textMuted),
          ),
          const SizedBox(height: 6),
          Text(
            completed ? strings.sessionDone : strings.sessionEndedEarly,
            style: Brand.body(size: 13.5, color: Brand.textMuted),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          FilledButton(
            onPressed: () {
              app.session.dismissFinished();
              Navigator.of(context).maybePop();
            },
            child: Text(strings.backToToday),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.paused});

  final double progress;
  final bool paused;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = size.width / 2 - 8;
    final Paint track = Paint()
      ..color = Brand.surfaceSoft
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, track);

    final Paint arc = Paint()
      ..color = paused ? Brand.textMuted : Brand.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    // توهّج تحت القوس.
    final Paint halo = Paint()
      ..color = (paused ? Brand.textMuted : Brand.accent).withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      halo,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.paused != paused;
}

/// نهاية الجلسة: خط ذهبي بيكمل ببطء. مش احتفال، مش كونفيتي.
class _GoldLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = Brand.accentSoft
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final Path path = Path()
      ..moveTo(0, size.height * 0.7)
      ..cubicTo(
        size.width * 0.35,
        size.height * 0.1,
        size.width * 0.6,
        size.height * 0.95,
        size.width,
        size.height * 0.35,
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_GoldLinePainter oldDelegate) => false;
}
