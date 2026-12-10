import 'package:flutter/material.dart';

import '../core/brand.dart';
import '../core/motion.dart';

/// خلفية بتوهّج موف: دواير ضوء ثابتة، بتتحرك ببطء لو الحركة مسموحة.
class GlowBackdrop extends StatefulWidget {
  const GlowBackdrop({super.key, required this.child});

  final Widget child;

  @override
  State<GlowBackdrop> createState() => _GlowBackdropState();
}

class _GlowBackdropState extends State<GlowBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 9));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _controller.stop();
      _controller.value = 0.35;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (BuildContext context, Widget? child) => CustomPaint(
              painter: _GlowPainter(t: _controller.value),
            ),
          ),
        ),
        Positioned.fill(child: widget.child),
      ],
    );
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Brand.background);

    void glow(Offset center, double radius, Color color, double opacity) {
      final Paint paint = Paint()
        ..shader = RadialGradient(
          colors: <Color>[color.withValues(alpha: opacity), color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    final double drift = (t - 0.5) * 0.12;
    glow(
      Offset(size.width * (0.18 + drift), size.height * 0.12),
      size.width * 0.75,
      Brand.glow,
      0.30,
    );
    glow(
      Offset(size.width * (0.92 - drift), size.height * 0.42),
      size.width * 0.62,
      Brand.accentSoft,
      0.14,
    );
    glow(
      Offset(size.width * 0.4, size.height * (0.96 - drift)),
      size.width * 0.8,
      Brand.accentStrong,
      0.16,
    );
  }

  @override
  bool shouldRepaint(_GlowPainter oldDelegate) => oldDelegate.t != t;
}

/// دخول هادي: شفافية + انزلاق بسيط، مرة واحدة.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = 18,
  });

  final Widget child;
  final Duration delay;
  final double offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.base,
  );

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) _controller.value = 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        final double value = Motion.emphasis.transform(_controller.value);
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, widget.offset * (1 - value)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// سكافولد بخلفية متوهّجة.
class GlowScaffold extends StatelessWidget {
  const GlowScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.bottomNavigationBar,
    this.floatingActionButton,
  });

  final Widget? body;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: appBar,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      body: GlowBackdrop(child: body ?? const SizedBox.shrink()),
    );
  }
}

/// نبض توهّج مستمر. بيتوقف خالص لما «تقليل الحركة» يكون مفعّل.
class GlowPulse extends StatefulWidget {
  const GlowPulse({
    super.key,
    required this.child,
    this.minOpacity = 0.22,
    this.maxOpacity = 0.55,
    this.radius = 34,
    this.cornerRadius = 28,
  });

  final Widget child;
  final double minOpacity;
  final double maxOpacity;
  final double radius;
  final double cornerRadius;

  @override
  State<GlowPulse> createState() => _GlowPulseState();
}

class _GlowPulseState extends State<GlowPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.ambient,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        final double value = _controller.value;
        final double opacity =
            widget.minOpacity + (widget.maxOpacity - widget.minOpacity) * value;
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.cornerRadius),
            boxShadow: Brand.glowShadow(blur: widget.radius, opacity: opacity),
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
