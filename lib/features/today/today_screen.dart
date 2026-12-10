import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/l10n.dart';
import '../../data/models.dart';
import '../../services/prayer_engine.dart';
import '../../services/quiet_mode.dart';
import '../../state/app_state.dart';
import '../../state/session_controller.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/common.dart';
import '../../widgets/motion.dart';
import '../prayer/prayer_times_screen.dart';
import '../session/session_flow.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key, this.onOpenApps});

  /// بيوصّل لتاب التطبيقات من غير ما الشاشة تعرف حاجة عن الـshell.
  final VoidCallback? onOpenApps;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    final AppState app = context.watch<AppState>();
    final DayPlan plan = app.plan;
    final DateTime cityDate = plan.cityNow;
    final List<FocusSession> todaySessions = app.sessionsForDay(cityDate);
    final DaySegment active = plan.activeSegment;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        children: <Widget>[
          _Header(app: app, strings: s, cityDate: cityDate),
          const SizedBox(height: 16),
          PrayerRingCard(app: app, plan: plan, strings: s),
          const SizedBox(height: 16),
          PrayerChips(plan: plan, strings: s, eastern: app.easternDigits),
          const SizedBox(height: 18),
          PrayerLogCard(app: app, strings: s),
          const SizedBox(height: 16),
          _SessionStartSlot(app: app, strings: s),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _TodayFocusCard(app: app, strings: s, sessions: todaySessions),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _BlockedAppsCard(app: app, strings: s, onTap: onOpenApps),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SegmentCard(app: app, strings: s, plan: plan, segment: active),
          const SizedBox(height: 20),
          SectionTitle(s.todaySessions),
          if (todaySessions.isEmpty)
            WateeraCard(
              child: Text(s.noSessionsToday, style: Brand.body(size: 14, color: Brand.textMuted)),
            )
          else
            WateeraCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < todaySessions.length; i++) ...<Widget>[
                    if (i > 0) const Divider(height: 1, color: Brand.border),
                    _SessionRow(
                      session: todaySessions[i],
                      strings: s,
                      eastern: app.easternDigits,
                    ),
                  ],
                ],
              ),
            ),
          if (app.settings.quietModeEnabled) ...<Widget>[
            const SizedBox(height: 20),
            _QuietRow(app: app, strings: s),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.app,
    required this.strings,
    required this.cityDate,
  });

  final AppState app;
  final AppStrings strings;
  final DateTime cityDate;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const BrandMark(size: 34),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                strings.appName,
                style: Brand.heading(size: 20, weight: 700),
              ),
              const SizedBox(height: 2),
              Text(
                '${weekdayName(cityDate, strings)} · ${hijriDate(cityDate, strings, eastern: app.easternDigits, offsetDays: app.settings.hijriOffsetDays)}',
                style: Brand.body(size: 11.5, color: Brand.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// حلقة العد التنازلي للوقفة الجاية. الضغط عليها بيفتح المواقيت.
class PrayerRingCard extends StatelessWidget {
  const PrayerRingCard({
    super.key,
    required this.app,
    required this.plan,
    required this.strings,
  });

  final AppState app;
  final DayPlan plan;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final PrayerMoment next = plan.nextPrayer;
    final DaySegment active = plan.activeSegment;
    final int total = active.length.inSeconds;
    final int elapsed = plan.now.difference(active.startAt).inSeconds;
    final double progress = total <= 0 ? 0 : (elapsed / total).clamp(0.0, 1.0);

    return GlowPulse(
      cornerRadius: 170,
      radius: 52,
      minOpacity: 0.14,
      maxOpacity: 0.32,
      child: Semantics(
        button: true,
        label: '${strings.nextPrayer}: ${next.prayer.label(strings)} '
            '${clockTime(next.cityTime, eastern: app.easternDigits, s: strings)}',
        hint: strings.prayerTimes,
        child: GestureDetector(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const PrayerTimesScreen()),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 268),
          child: CustomPaint(
            painter: _PrayerRingPainter(progress: progress),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    strings.nextPrayer,
                    style: Brand.body(size: 12, color: Brand.textMuted),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    next.prayer.label(strings),
                    style: Brand.heading(size: 30),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    clockTime(
                      next.cityTime,
                      eastern: app.easternDigits,
                      s: strings,
                    ),
                    style: Brand.numbers(
                      size: 18,
                      color: Brand.accent,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Brand.background.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Brand.border),
                    ),
                    child: Text(
                      '${strings.remainingLabel} ${durationPhrase(plan.untilNextPrayer, strings)}',
                      style: Brand.body(
                        size: 13,
                        color: Brand.textPrimary,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}

class _PrayerRingPainter extends CustomPainter {
  _PrayerRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 10;

    final Paint track = Paint()
      ..color = Brand.surfaceSoft
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;
    canvas.drawCircle(center, radius, track);

    final Rect rect = Rect.fromCircle(center: center, radius: radius);
    final Paint halo = Paint()
      ..color = Brand.accent.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, halo);

    final Paint arc = Paint()
      ..shader = const SweepGradient(
        colors: <Color>[Brand.accentStrong, Brand.accentSoft, Brand.accent],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, arc);
  }

  @override
  bool shouldRepaint(_PrayerRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// صف المواقيت الخمسة. الضغط على أي واحد بيفتح شاشة المواقيت.
class PrayerChips extends StatelessWidget {
  const PrayerChips({
    super.key,
    required this.plan,
    required this.strings,
    required this.eastern,
  });

  final DayPlan plan;
  final AppStrings strings;
  final bool eastern;

  @override
  Widget build(BuildContext context) {
    final PrayerKey next = plan.nextPrayer.prayer;
    final bool large = isLargeText(context);
    final List<Widget> chips = <Widget>[
      for (final PrayerKey key in prayerOrder) _chip(context, key, next),
    ];
    if (large) {
      // مع الخط الكبير الأشرطة المتساوية بتقصّ الوقت، فبنخليها تتزحلق أفقيًا.
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final Widget chip in chips)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: SizedBox(width: 88, child: chip),
              ),
          ],
        ),
      );
    }
    return Row(
      children: <Widget>[
        for (final Widget chip in chips)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: chip,
            ),
          ),
      ],
    );
  }

  Widget _chip(BuildContext context, PrayerKey key, PrayerKey next) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const PrayerTimesScreen()),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: key == next ? Brand.accentTint : Brand.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: key == next ? Brand.accent : Brand.border,
          ),
          boxShadow: key == next
              ? Brand.glowShadow(blur: 18, opacity: 0.35)
              : null,
        ),
        child: Column(
          children: <Widget>[
            Icon(
              key == PrayerKey.sunrise
                  ? Icons.wb_twilight
                  : (key == next ? Icons.brightness_1 : Icons.circle_outlined),
              size: key == PrayerKey.sunrise ? 14 : 8,
              color: key == next ? Brand.accent : Brand.textMuted,
            ),
            const SizedBox(height: 6),
            Text(
              key.label(strings),
              style: Brand.body(
                size: 11,
                weight: key == next ? FontWeight.w700 : FontWeight.w400,
                color: key == next ? Brand.textPrimary : Brand.textMuted,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
            const SizedBox(height: 3),
            Text(
              plan.formattedTime(key, eastern: eastern, strings: strings),
              style: Brand.numbers(
                size: 11,
                weight: key == next ? FontWeight.w700 : FontWeight.w500,
                color: key == next ? Brand.accent : Brand.textMuted,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }
}

/// سجل الصلاة: خمس وقفات، المستخدم بيعلّم اللي صلاها. مفيش عدّاد فايت.
class PrayerLogCard extends StatelessWidget {
  const PrayerLogCard({super.key, required this.app, required this.strings});

  final AppState app;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final List<PrayerKey> prayers =
        prayerOrder.where((PrayerKey k) => k.isPrayer).toList();
    return WateeraCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            strings.prayerLogTitle,
            style: Brand.body(size: 14, weight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            strings.prayerLogHint,
            style: Brand.body(size: 11.5, color: Brand.textMuted),
          ),
          const SizedBox(height: 10),
          if (isLargeText(context))
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final PrayerKey prayer in prayers)
                  SizedBox(
                    width: 96,
                    child: _PrayerMarkPill(
                      key: ValueKey<String>('prayer-mark-${prayer.name}'),
                      app: app,
                      strings: strings,
                      prayer: prayer,
                    ),
                  ),
              ],
            )
          else
            Row(
              children: <Widget>[
                for (final PrayerKey prayer in prayers)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: _PrayerMarkPill(
                        key: ValueKey<String>('prayer-mark-${prayer.name}'),
                        app: app,
                        strings: strings,
                        prayer: prayer,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _PrayerMarkPill extends StatelessWidget {
  const _PrayerMarkPill({
    super.key,
    required this.app,
    required this.strings,
    required this.prayer,
  });

  final AppState app;
  final AppStrings strings;
  final PrayerKey prayer;

  @override
  Widget build(BuildContext context) {
    final bool marked = app.isPrayedToday(prayer);
    final bool enabled = marked || app.canMarkPrayed(prayer);
    final Color fg = marked
        ? Brand.background
        : (enabled ? Brand.textPrimary : Brand.textMuted.withValues(alpha: 0.45));
    return Semantics(
      button: true,
      toggled: marked,
      label: prayer.label(strings),
      child: InkWell(
        onTap: enabled ? () => context.read<AppState>().togglePrayed(prayer) : null,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: marked ? Brand.accent : Brand.surfaceSoft.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: marked ? Brand.accent : Brand.border),
          ),
          child: Column(
            children: <Widget>[
              if (marked)
                Icon(Icons.check_rounded, size: 14, color: Brand.background)
              else
                const SizedBox(height: 14),
              const SizedBox(height: 2),
              Text(
                prayer.label(strings),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Brand.body(size: 11.5, weight: FontWeight.w600, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// الكارت والزر بيعيدوا البناء مع الجلسة بس، مش الصفحة كلها كل ثانية.
class _SessionStartSlot extends StatelessWidget {
  const _SessionStartSlot({required this.app, required this.strings});

  final AppState app;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app.session,
      builder: (BuildContext context, Widget? _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (app.session.isActive) ...<Widget>[
              _RunningSessionCard(app: app, strings: strings),
              const SizedBox(height: 12),
            ],
            _StartSessionButton(app: app, strings: strings),
          ],
        );
      },
    );
  }
}

/// كارت الجلسة الشغالة: بيوريك إن فيه جلسة مفتوحة ويرجّعك لها بدل ما تضيع.
class _RunningSessionCard extends StatelessWidget {
  const _RunningSessionCard({required this.app, required this.strings});

  final AppState app;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final SessionController session = app.session;
    return WateeraCard(
          onTap: () => reopenRunningSession(context),
          child: Row(
            children: <Widget>[
              Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Brand.accentSoft,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      strings.sessionRunningCard,
                      style: Brand.body(size: 14, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      session.phase == SessionPhase.paused
                          ? strings.sessionPaused
                          : '${strings.remainingLabel} ${durationPhrase(Duration(seconds: session.remainingSeconds), strings)}',
                      style: Brand.body(size: 12, color: Brand.textMuted),
                    ),
                  ],
                ),
              ),
              Text(
                strings.openSession,
                style: Brand.body(size: 12.5, color: Brand.accent),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_left, size: 18, color: Brand.accent),
            ],
          ),
        );
  }
}

class _StartSessionButton extends StatelessWidget {
  const _StartSessionButton({required this.app, required this.strings});

  final AppState app;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (app.session.isActive) {
          reopenRunningSession(context);
        } else {
          openSessionFlow(context);
        }
      },
      child: Container(
        height: 58,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: <Color>[Brand.accentSoft, Brand.accent, Brand.accentStrong],
          ),
          borderRadius: BorderRadius.circular(999),
          boxShadow: Brand.glowShadow(blur: 34, opacity: 0.45),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Icon(
              Icons.play_arrow_rounded,
              color: Brand.background,
              size: 22,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                strings.startFocus,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Brand.body(
                  size: 16,
                  weight: FontWeight.w700,
                  color: Brand.background,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayFocusCard extends StatelessWidget {
  const _TodayFocusCard({
    required this.app,
    required this.strings,
    required this.sessions,
  });

  final AppState app;
  final AppStrings strings;
  final List<FocusSession> sessions;

  @override
  Widget build(BuildContext context) {
    final int minutes = sessions.fold<int>(
      0,
      (int sum, FocusSession s) => sum + (s.actualSeconds / 60).round(),
    );
    final int completed = sessions
        .where((FocusSession s) => s.completed)
        .length;

    return WateeraCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            strings.focusToday,
            style: Brand.body(size: 11.5, color: Brand.textMuted),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(
                toDigits('$minutes', eastern: app.easternDigits),
                style: Brand.numbers(
                  size: 26,
                  color: Brand.textPrimary,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  strings.minutesShort,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Brand.body(size: 11.5, color: Brand.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${toDigits('$completed', eastern: app.easternDigits)} ${strings.sessionsCompleted}',
            style: Brand.body(size: 11, color: Brand.textMuted),
          ),
        ],
      ),
    );
  }
}

class _BlockedAppsCard extends StatelessWidget {
  const _BlockedAppsCard({
    required this.app,
    required this.strings,
    this.onTap,
  });

  final AppState app;
  final AppStrings strings;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final int count = app.blockedPackages.length;
    final bool chosen = app.settings.blockedPackagesChosen;
    return WateeraCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.lock_outline, size: 13, color: Brand.accent),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  chosen ? strings.blockedAppsClosed : strings.blockedAppsTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Brand.body(size: 11.5, color: Brand.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (chosen)
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: <Widget>[
                Text(
                  toDigits('$count', eastern: app.easternDigits),
                  style: Brand.numbers(
                    size: 26,
                    color: Brand.textPrimary,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    strings.appsWord,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Brand.body(size: 11.5, color: Brand.textMuted),
                  ),
                ),
              ],
            )
          else
            Text(
              strings.blockedAppsChoose,
              style: Brand.body(size: 15, weight: FontWeight.w600, color: Brand.accent),
            ),
          const SizedBox(height: 6),
          Text(
            chosen ? strings.blockedAppsHint : strings.blockedAppsChooseHint,
            style: Brand.body(size: 11, color: Brand.textMuted),
          ),
        ],
      ),
    );
  }
}

class SegmentCard extends StatelessWidget {
  const SegmentCard({
    super.key,
    required this.app,
    required this.strings,
    required this.plan,
    required this.segment,
  });

  final AppState app;
  final AppStrings strings;
  final DayPlan plan;
  final DaySegment segment;

  @override
  Widget build(BuildContext context) {
    final List<DayTask> tasks = app.tasksForSegment(segment.start);

    return WateeraCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  strings.isArabic
                      ? 'بعد ${segment.start.label(strings)}'
                      : 'After ${segment.start.label(strings)}',
                  style: Brand.heading(size: 18, weight: 600),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Tag(
                  durationPhrase(segment.endAt.difference(plan.now), strings),
                  color: Brand.background,
                  textColor: Brand.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            strings.tasksOfSegment,
            style: Brand.body(size: 12.5, color: Brand.textMuted),
          ),
          const SizedBox(height: 6),
          if (tasks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                strings.noTasks,
                style: Brand.body(size: 13.5, color: Brand.textMuted),
              ),
            ),
          for (final DayTask task in tasks)
            _TaskRow(
              task: task,
              onFocus: task.done
                  ? null
                  : () => openSessionFlow(context, taskId: task.id),
              onToggle: () {
                HapticFeedback.selectionClick().catchError((Object _) {});
                context.read<AppState>().toggleTask(task.id);
              },
              onDelete: () => context.read<AppState>().deleteTask(task.id),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => _addTask(context, segment.start),
              icon: const Icon(Icons.add, size: 18),
              label: Text(
                strings.addTask,
                style: Brand.body(size: 13.5, weight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 6),
          FilledButton(
            onPressed: () => openSessionFlow(context),
            child: Text(strings.startSession),
          ),
        ],
      ),
    );
  }

  Future<void> _addTask(BuildContext context, PrayerKey segmentKey) async {
    final TextEditingController controller = TextEditingController();
    final String? title = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: Brand.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          strings.addTask,
          style: Brand.heading(size: 18, weight: 600),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: strings.taskHint),
          onSubmitted: (String value) => Navigator.of(dialogContext).pop(value),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(strings.save),
          ),
        ],
      ),
    );
    final String trimmed = title?.trim() ?? '';
    if (trimmed.isEmpty) return;
    if (!context.mounted) return;
    await context.read<AppState>().addTask(trimmed, segmentKey);
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.task,
    required this.onToggle,
    required this.onDelete,
    this.onFocus,
  });

  final DayTask task;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback? onFocus;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      onLongPress: onDelete,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: <Widget>[
            AnimatedContainer(
              duration: Brand.motion,
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: task.done ? Brand.accent : Brand.surfaceSoft,
                  width: 1.5,
                ),
                color: task.done ? Brand.accent : Colors.transparent,
              ),
              child: task.done
                  ? const Icon(Icons.check, size: 14, color: Brand.background)
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                task.title,
                style:
                    Brand.body(
                      size: 14.5,
                      color: task.done ? Brand.textMuted : Brand.textPrimary,
                    ).copyWith(
                      decoration: task.done ? TextDecoration.lineThrough : null,
                    ),
              ),
            ),
            if (onFocus != null)
              IconButton(
                key: Key('task-focus-${task.id}'),
                onPressed: onFocus,
                tooltip: StringsScope.of(context).focusOnTask,
                icon: const Icon(Icons.play_circle_outline, size: 20),
                color: Brand.accent,
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({
    required this.session,
    required this.strings,
    required this.eastern,
  });

  final FocusSession session;
  final AppStrings strings;
  final bool eastern;

  @override
  Widget build(BuildContext context) {
    final DateTime start = session.startedAt.toLocal();
    final String duration = minutesPhrase(
      (session.actualSeconds / 60).round(),
      strings,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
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
            clockTime(start, eastern: eastern, s: strings),
            style: Brand.numbers(size: 13.5, weight: FontWeight.w600),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              duration,
              style: Brand.body(size: 13.5, color: Brand.textMuted),
            ),
          ),
          Text(
            session.completed ? strings.completed : strings.partial,
            style: Brand.body(
              size: 12,
              color: session.completed ? Brand.accent : Brand.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuietRow extends StatelessWidget {
  const _QuietRow({required this.app, required this.strings});

  final AppState app;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final bool supported = app.quietState.status != QuietStatus.unsupported;
    return WateeraCard(
      child: Row(
        children: <Widget>[
          Icon(
            supported ? Icons.do_not_disturb_on_outlined : Icons.info_outline,
            color: supported ? Brand.accent : Brand.textMuted,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              supported ? strings.quietOn : strings.quietUnsupported,
              style: Brand.body(
                size: 13.5,
                color: supported ? Brand.textPrimary : Brand.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
