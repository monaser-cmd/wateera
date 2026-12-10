import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/l10n.dart';
import '../../data/models.dart';
import '../../services/prayer_engine.dart';
import '../../services/sensors.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/motion.dart';
import '../settings/pickers.dart';

class PrayerTimesScreen extends StatelessWidget {
  const PrayerTimesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    final AppState app = context.watch<AppState>();
    final DayPlan plan = app.plan;
    final PrayerKey next = plan.nextPrayer.prayer;

    // الشاشة دي route لوحدها: لازم خلفية براند بتترسم، مش صفحة شفافة
    // (الشفافية بتطلع بيضا على الجهاز)، ولازم Material تحتها عشان ستايل النص.
    return GlowScaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: <Widget>[
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _BackPill(onTap: () => Navigator.of(context).maybePop()),
            ),
            const SizedBox(height: 6),
            Text(s.prayerTimes, style: Brand.heading(size: 28)),
            const SizedBox(height: 4),
            Text(
              '${plan.city.name(s)} · ${gregorianDate(plan.cityNow, s, eastern: app.easternDigits)}',
              style: Brand.body(size: 13, color: Brand.textMuted),
            ),
            const SizedBox(height: 18),
            WateeraCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < prayerOrder.length; i++) ...<Widget>[
                    if (i > 0) const Divider(height: 1, color: Brand.border),
                    _PrayerRow(
                      key: ValueKey<PrayerKey>(prayerOrder[i]),
                      prayer: prayerOrder[i],
                      time: plan.formattedTime(
                        prayerOrder[i],
                        eastern: app.easternDigits,
                        strings: s,
                      ),
                      isNext: prayerOrder[i] == next,
                      adjustment: app.settings.adjustmentFor(prayerOrder[i]),
                      strings: s,
                      eastern: app.easternDigits,
                    ),
                  ],
                ],
              ),
            ),
            if (plan.today.estimated) ...<Widget>[
              const SizedBox(height: 12),
              WateeraCard(
                child: Text(
                  s.prayerTimesEstimated,
                  style: Brand.body(size: 12.5, color: Brand.textMuted, height: 1.7),
                ),
              ),
            ],
            const SizedBox(height: 16),
            WateeraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    s.method,
                    style: Brand.body(size: 12.5, color: Brand.textMuted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    app.settings.method.label(s),
                    style: Brand.body(size: 15, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    app.settings.method.angles(s),
                    style: Brand.body(size: 12.5, color: Brand.textMuted),
                  ),
                  const Hairline(),
                  Text(
                    s.methodNote,
                    style: Brand.body(
                      size: 12.5,
                      color: Brand.textMuted,
                      height: 1.7,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            WateeraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    s.qibla,
                    style: Brand.body(size: 12.5, color: Brand.textMuted),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: QiblaCompass(
                      qiblaDegrees: PrayerEngine.qiblaDegrees(plan.city),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        '${toDigits(PrayerEngine.qiblaDegrees(plan.city).toStringAsFixed(1), eastern: app.easternDigits)}°',
                        style: Brand.numbers(size: 22, weight: FontWeight.w700),
                      ),
                      const SizedBox(width: 6),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          s.qiblaHint,
                          style: Brand.body(size: 12, color: Brand.textMuted),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            WateeraCard(
              onTap: () async {
                final Map<String, int>? next = await showAdjustmentsSheet(
                  context,
                  current: app.settings.adjustments,
                );
                if (next == null || !context.mounted) return;
                await context.read<AppState>().patchSettings(
                  (AppSettings current) => current.copyWith(adjustments: next),
                );
              },
              child: Row(
                children: <Widget>[
                  const Icon(Icons.tune, size: 20, color: Brand.accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(s.adjustments, style: Brand.body(size: 15)),
                  ),
                  const Icon(
                    Icons.chevron_left,
                    size: 20,
                    color: Brand.textMuted,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    super.key,
    required this.prayer,
    required this.time,
    required this.isNext,
    required this.adjustment,
    required this.strings,
    required this.eastern,
  });

  final PrayerKey prayer;
  final String time;
  final bool isNext;
  final int adjustment;
  final AppStrings strings;
  final bool eastern;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 2),
      child: Row(
        children: <Widget>[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isNext
                  ? Brand.accentSoft
                  : (prayer.isPrayer ? Brand.surfaceSoft : Colors.transparent),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              prayer.label(strings),
              style: Brand.body(
                size: 15.5,
                weight: isNext ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          if (adjustment != 0) ...<Widget>[
            Text(
              toDigits(
                adjustment > 0 ? '+$adjustment' : '$adjustment',
                eastern: eastern,
              ),
              style: Brand.body(size: 11.5, color: Brand.textMuted),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            time,
            style: Brand.numbers(
              size: 15,
              weight: isNext ? FontWeight.w700 : FontWeight.w500,
              color: isNext ? Brand.accent : Brand.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// سهم رجوع صغير بشكل التطبيق، مش app bar.
class _BackPill extends StatelessWidget {
  const _BackPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: MaterialLocalizations.of(context).backButtonTooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Brand.surface,
            shape: BoxShape.circle,
            border: Border.all(color: Brand.border),
          ),
          child: const Icon(
            Icons.arrow_back,
            size: 18,
            color: Brand.textPrimary,
          ),
        ),
      ),
    );
  }
}

/// قوس القبلة: الإبرة بتلف مع سمت الجهاز، فبتفضل مشيرة للكعبة مهما لفّيت.
///
/// لو الجهاز مفيهوش بوصلة بنقولها بصراحة والرقم بيفضل موجود. ولو الموبايل مايل
/// بدرجة كبيرة بنطلب من المستخدم يقرّبه من الأفق بدل ما نعرض زاوية غلط.
class QiblaCompass extends StatefulWidget {
  const QiblaCompass({super.key, required this.qiblaDegrees});

  final double qiblaDegrees;

  @override
  State<QiblaCompass> createState() => _QiblaCompassState();
}

class _QiblaCompassState extends State<QiblaCompass> {
  CompassService? _service;
  CompassReading? _reading;
  bool _unsupported = false;

  @override
  void initState() {
    super.initState();
    final CompassService service = context.read<AppState>().compass;
    _service = service;
    final City city = context.read<AppState>().plan.city;
    service.start((CompassReading reading) {
      if (!mounted) return;
      setState(() => _reading = reading);
    }, latitude: city.latitude, longitude: city.longitude).then((CompassStatus status) {
      if (!mounted) return;
      if (status != CompassStatus.ready) setState(() => _unsupported = true);
    });
  }

  @override
  void dispose() {
    _service?.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    if (_unsupported) {
      return Text(
        s.qiblaNoCompass,
        textAlign: TextAlign.center,
        style: Brand.body(size: 12.5, color: Brand.textMuted),
      );
    }
    final CompassReading? reading = _reading;
    if (reading == null) {
      return const SizedBox(height: 12);
    }
    if (!isDeviceLevel(reading.tiltDegrees)) {
      return Text(
        s.qiblaLevelHint,
        textAlign: TextAlign.center,
        style: Brand.body(size: 12.5, color: Brand.textMuted),
      );
    }

    final double bearing =
        qiblaBearing(qiblaDegrees: widget.qiblaDegrees, deviceAzimuth: reading.azimuthDegrees);
    return SizedBox(
      key: const Key('qibla-compass'),
      width: 150,
      height: 150,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          CustomPaint(
            size: const Size(150, 150),
            painter: _QiblaRingPainter(),
          ),
          Transform.rotate(
            key: const Key('qibla-needle'),
            angle: bearing * math.pi / 180,
            child: Align(
              alignment: Alignment.topCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.navigation, size: 26, color: Brand.accentSoft),
                  const SizedBox(height: 2),
                  Container(width: 2, height: 42, color: Brand.accent),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QiblaRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = size.width / 2 - 2;
    final Paint ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Brand.border;
    canvas.drawCircle(center, radius, ring);

    final Paint tick = Paint()
      ..strokeWidth = 1.5
      ..color = Brand.textMuted.withValues(alpha: 0.45);
    for (int i = 0; i < 36; i++) {
      final double angle = i * 10 * math.pi / 180;
      final bool major = i % 9 == 0;
      final double inner = radius - (major ? 10 : 5);
      canvas.drawLine(
        center + Offset(math.sin(angle), -math.cos(angle)) * inner,
        center + Offset(math.sin(angle), -math.cos(angle)) * radius,
        tick,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
