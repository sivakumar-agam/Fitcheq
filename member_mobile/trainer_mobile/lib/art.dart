import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'glass.dart';
import 'motion.dart';

/// Original gym illustrations, drawn in code: simple gold line work with a
/// soft duotone fill. All of them are decorative and hidden from screen readers.
enum ArtShape { dumbbell, kettlebell, pulse, bowl }

/// Gold on dark; a deeper gold on light so the lines stay visible.
Color artColor(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? FQ.gold : const Color(0xFFB58A17);

class DumbbellArt extends StatelessWidget {
  const DumbbellArt({super.key, this.size = 48, this.color});
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => _ShapeArt(ArtShape.dumbbell, size, color);
}

class KettlebellArt extends StatelessWidget {
  const KettlebellArt({super.key, this.size = 48, this.color});
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => _ShapeArt(ArtShape.kettlebell, size, color);
}

class PulseArt extends StatelessWidget {
  const PulseArt({super.key, this.size = 48, this.color});
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => _ShapeArt(ArtShape.pulse, size, color);
}

class BowlArt extends StatelessWidget {
  const BowlArt({super.key, this.size = 48, this.color});
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => _ShapeArt(ArtShape.bowl, size, color);
}

class _ShapeArt extends StatelessWidget {
  const _ShapeArt(this.shape, this.size, this.color);
  final ArtShape shape;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox.square(dimension: size, child: CustomPaint(painter: _ShapePainter(shape, color ?? artColor(context)))),
      );
}

class _ShapePainter extends CustomPainter {
  _ShapePainter(this.shape, this.color);
  final ArtShape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => paintShape(canvas, Offset.zero & size, shape, color);

  @override
  bool shouldRepaint(_ShapePainter old) => old.shape != shape || old.color != color;
}

/// Paints [shape] centred in [rect]. [progress] (0 to 1) draws the pulse line
/// part of the way; the other shapes ignore it.
void paintShape(Canvas canvas, Rect rect, ArtShape shape, Color color, {double progress = 1}) {
  if (shape == ArtShape.pulse) {
    // The pulse keeps a wide, low profile inside a square box.
    final r = Rect.fromCenter(center: rect.center, width: rect.shortestSide, height: rect.shortestSide * 0.6);
    paintPulse(canvas, r, color, strokeWidth: math.max(1.5, rect.shortestSide * 0.05), progress: progress);
    return;
  }
  // Every other shape is designed on a 100 x 100 grid.
  final s = rect.shortestSide / 100;
  canvas.save();
  canvas.translate(rect.center.dx - 50 * s, rect.center.dy - 50 * s);
  canvas.scale(s);
  final line = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4.5
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final fill = Paint()..color = color.withValues(alpha: 0.2);
  void both(RRect r) {
    canvas.drawRRect(r, fill);
    canvas.drawRRect(r, line);
  }

  switch (shape) {
    case ArtShape.dumbbell:
      canvas.translate(50, 50);
      canvas.rotate(-0.32);
      canvas.translate(-50, -50);
      const r = Radius.circular(4);
      both(RRect.fromLTRBR(28, 45, 72, 55, const Radius.circular(3)));
      both(RRect.fromLTRBR(18, 26, 30, 74, r));
      both(RRect.fromLTRBR(70, 26, 82, 74, r));
      both(RRect.fromLTRBR(7, 35, 18, 65, r));
      both(RRect.fromLTRBR(82, 35, 93, 65, r));
    case ArtShape.kettlebell:
      final handle = Path()
        ..moveTo(35, 46)
        ..cubicTo(23, 10, 77, 10, 65, 46);
      canvas.drawPath(handle, Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round);
      canvas.drawCircle(const Offset(50, 64), 27, fill);
      canvas.drawCircle(const Offset(50, 64), 27, line);
      canvas.drawArc(
        Rect.fromCircle(center: const Offset(50, 64), radius: 17),
        math.pi * 1.08,
        math.pi * 0.42,
        false,
        Paint()
          ..color = color.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round,
      );
    case ArtShape.bowl:
      final bowl = Path()
        ..moveTo(88, 52)
        ..arcTo(const Rect.fromLTRB(12, 20, 88, 84), 0, math.pi, false)
        ..close();
      canvas.drawPath(bowl, fill);
      canvas.drawPath(bowl, line);
      canvas.drawLine(const Offset(6, 52), const Offset(94, 52), line);
      canvas.drawLine(const Offset(38, 89), const Offset(62, 89), line);
      final steam = Paint()
        ..color = color.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round;
      for (final (x, top) in const [(34.0, 22.0), (50.0, 12.0), (66.0, 22.0)]) {
        canvas.drawPath(
          Path()
            ..moveTo(x, 42)
            ..cubicTo(x - 7, 42 - (42 - top) * 0.33, x + 7, 42 - (42 - top) * 0.66, x, top),
          steam,
        );
      }
    case ArtShape.pulse:
      break;
  }
  canvas.restore();
}

/// A heart-rate trace across [rect], drawn up to [progress] with a dot at its tip.
void paintPulse(Canvas canvas, Rect rect, Color color, {double strokeWidth = 3, double progress = 1}) {
  if (progress <= 0) return;
  const points = [(0.0, 0.5), (0.26, 0.5), (0.34, 0.22), (0.45, 0.92), (0.56, 0.02), (0.65, 0.68), (0.71, 0.5), (1.0, 0.5)];
  final path = Path();
  for (var i = 0; i < points.length; i++) {
    final x = rect.left + rect.width * points[i].$1;
    final y = rect.top + rect.height * points[i].$2;
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  final paint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  for (final metric in path.computeMetrics()) {
    final end = metric.length * progress.clamp(0.0, 1.0);
    canvas.drawPath(metric.extractPath(0, end), paint);
    final tip = metric.getTangentForOffset(end);
    if (tip != null) {
      canvas.drawCircle(tip.position, strokeWidth * 2.2, Paint()..color = color.withValues(alpha: 0.25));
      canvas.drawCircle(tip.position, strokeWidth * 1.1, Paint()..color = color);
    }
  }
}

/// Decorative hero: a soft gold glow and gradient rings around one shape,
/// optionally with a pulse line beneath it. The rings turn into place and the
/// pulse draws itself once, then everything rests.
class HeroArt extends StatefulWidget {
  const HeroArt({super.key, this.size = 160, this.shape = ArtShape.dumbbell, this.pulse = false, this.color});
  final double size;
  final ArtShape shape;
  final bool pulse;
  final Color? color;

  @override
  State<HeroArt> createState() => _HeroArtState();
}

class _HeroArtState extends State<HeroArt> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  late final CurvedAnimation _t = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.value = 1;
    } else if (!_started) {
      _c.forward();
    }
    _started = true;
  }

  @override
  void dispose() {
    _t.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? artColor(context);
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.size,
          child: CustomPaint(painter: _HeroPainter(widget.shape, widget.pulse, color, _t)),
        ),
      ),
    );
  }
}

class _HeroPainter extends CustomPainter {
  _HeroPainter(this.shape, this.pulse, this.color, this.t) : super(repaint: t);
  final ArtShape shape;
  final bool pulse;
  final Color color;
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final p = t.value;

    canvas.drawCircle(
      c,
      radius,
      Paint()
        ..shader = RadialGradient(colors: [color.withValues(alpha: 0.26 * p), color.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: radius)),
    );

    // Three rings, each a sweep that fades out, turning into its resting angle.
    const rings = [(0.94, 1.5, 0.6, 1.0), (0.74, 2.2, 3.4, -1.0), (0.54, 1.5, 1.9, 1.0)];
    for (final (scale, width, angle, direction) in rings) {
      final r = radius * scale - width;
      final rect = Rect.fromCircle(center: c, radius: r);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..shader = SweepGradient(
            colors: [color.withValues(alpha: 0), color.withValues(alpha: 0.75 * p), color.withValues(alpha: 0)],
            stops: const [0.05, 0.5, 0.95],
            transform: GradientRotation(angle + direction * (1 - p) * math.pi * 0.75),
          ).createShader(rect),
      );
    }

    final side = radius * (pulse ? 0.92 : 1.05);
    final centre = pulse ? c.translate(0, -radius * 0.16) : c;
    paintShape(canvas, Rect.fromCenter(center: centre, width: side, height: side), shape, color, progress: p);
    if (pulse) {
      final r = Rect.fromLTWH(c.dx - radius * 0.64, c.dy + radius * 0.3, radius * 1.28, radius * 0.36);
      paintPulse(canvas, r, color, strokeWidth: math.max(1.5, radius * 0.035), progress: p);
    }
  }

  @override
  bool shouldRepaint(_HeroPainter old) => old.shape != shape || old.pulse != pulse || old.color != color || old.t != t;
}
