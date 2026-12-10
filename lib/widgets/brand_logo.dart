import 'dart:ui' show PathMetric, Tangent;

import 'package:flutter/material.dart';

import '../core/brand.dart';

/// أيقونة وتيرة: خمس نقاط على خط واحد منحني، والخط بيكمل بعد النقطة الخامسة.
/// من غير هلال، ومن غير مسجد، ومن غير أي حرف.
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = 96,
    this.background = Brand.surfaceRaised,
    this.dotColor = Brand.accentSoft,
    this.lineColor = Brand.accent,
    this.padded = true,
  });

  final double size;
  final Color background;
  final Color dotColor;
  final Color lineColor;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrandMarkPainter(
          background: background,
          dotColor: dotColor,
          lineColor: lineColor,
          padded: padded,
        ),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  _BrandMarkPainter({
    required this.background,
    required this.dotColor,
    required this.lineColor,
    required this.padded,
  });

  final Color background;
  final Color dotColor;
  final Color lineColor;
  final bool padded;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final RRect rounded = RRect.fromRectAndRadius(
      rect,
      Radius.circular(size.shortestSide * 0.24),
    );
    if (background.a > 0) {
      canvas.drawRRect(rounded, Paint()..color = background);
    }

    final double inset = padded ? size.shortestSide * 0.2 : size.shortestSide * 0.06;
    final Rect area = Rect.fromLTRB(
      inset,
      inset + size.height * 0.02,
      size.width - inset,
      size.height - inset,
    );

    final Path path = Path()
      ..moveTo(area.left, area.bottom - area.height * 0.18)
      ..cubicTo(
        area.left + area.width * 0.28,
        area.bottom + area.height * 0.02,
        area.left + area.width * 0.42,
        area.top + area.height * 0.62,
        area.left + area.width * 0.58,
        area.top + area.height * 0.44,
      )
      ..cubicTo(
        area.left + area.width * 0.74,
        area.top + area.height * 0.26,
        area.left + area.width * 0.78,
        area.top + area.height * 0.08,
        area.right,
        area.top + area.height * 0.02,
      );

    final Paint linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * (padded ? 0.045 : 0.055)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, linePaint);

    final PathMetric metric = path.computeMetrics().first;
    final double length = metric.length;
    final double dotRadius = size.shortestSide * (padded ? 0.052 : 0.062);

    for (int i = 0; i < 5; i++) {
      final double t = 0.13 + i * 0.16;
      final Tangent? tangent = metric.getTangentForOffset(length * t);
      if (tangent == null) continue;
      canvas.drawCircle(tangent.position, dotRadius, Paint()..color = dotColor);
    }
  }

  @override
  bool shouldRepaint(_BrandMarkPainter oldDelegate) =>
      oldDelegate.background != background ||
      oldDelegate.dotColor != dotColor ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.padded != padded;
}

/// الشعار الأفقي: العلامة + الاسم.
class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, required this.name, this.size = 44});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        BrandMark(size: size),
        const SizedBox(width: 12),
        Text(name, style: Brand.heading(size: size * 0.5, weight: 700)),
      ],
    );
  }
}
