import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'glass.dart';
import 'motion.dart';

/// Original gym illustrations drawn in code: simple gold line and duotone
/// shapes, no asset files, no text. All are decorative and hidden from
/// screen readers.
enum ArtShape { dumbbell, kettlebell, stopwatch, clipboard, pulse }

/// Gold that still reads on the light theme.
Color artColor(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? FQ.gold : const Color(0xFFA87B12);

class DumbbellArt extends StatelessWidget {
  const DumbbellArt({super.key, this.size = 72, this.color});
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => _Art(size, ArtShape.dumbbell, color, false);
}

class KettlebellArt extends StatelessWidget {
  const KettlebellArt({super.key, this.size = 72, this.color});
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => _Art(size, ArtShape.kettlebell, color, false);
}

/// The coach's stopwatch.
class StopwatchArt extends StatelessWidget {
  const StopwatchArt({super.key, this.size = 72, this.color});
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => _Art(size, ArtShape.stopwatch, color, false);
}

/// A plan on a clipboard.
class ClipboardArt extends StatelessWidget {
  const ClipboardArt({super.key, this.size = 72, this.color});
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => _Art(size, ArtShape.clipboard, color, false);
}

class PulseArt extends StatelessWidget {
  const PulseArt({super.key, this.size = 72, this.color});
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => _Art(size, ArtShape.pulse, color, false);
}

/// Soft gold rings and glow with one of the shapes in the middle.
class HeroArt extends StatelessWidget {
  const HeroArt({super.key, this.size = 120, this.shape = ArtShape.dumbbell, this.color});
  final double size;
  final ArtShape shape;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    // The rings turn into place once, then rest. Still under reduced motion.
    if (reduceMotion(context)) return _Art(size, shape, color, true);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => _Art(size, shape, color, true, t),
    );
  }
}

class _Art extends StatelessWidget {
  const _Art(this.size, this.shape, this.color, this.hero, [this.t = 1]);
  final double t;
  final double size;
  final ArtShape shape;
  final Color? color;
  final bool hero;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(size: Size.square(size), painter: _ArtPainter(shape, color ?? artColor(context), hero, t)),
        ),
      );
}

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.shape, this.color, this.hero, [this.t = 1]);
  final double t; // 0 to 1: how far the hero rings have turned into place
  final ArtShape shape;
  final Color color;
  final bool hero;

  @override
  void paint(Canvas canvas, Size size) {
    // Everything is drawn on a 100 x 100 board.
    canvas.save();
    canvas.scale(size.shortestSide / 100);
    if (hero) {
      canvas.save();
      canvas.translate(50, 50);
      canvas.rotate((1 - t) * math.pi * 0.6);
      canvas.translate(-50, -50);
      canvas.saveLayer(const Rect.fromLTWH(0, 0, 100, 100), Paint()..color = Color.fromRGBO(0, 0, 0, t.clamp(0.0, 1.0)));
      _rings(canvas);
      canvas.restore();
      canvas.restore();
    }
    // The shape gets its own layer: plates and discs erase the lines behind
    // them, and that must not cut into the rings or the card underneath.
    canvas.saveLayer(const Rect.fromLTWH(0, 0, 100, 100), Paint());
    if (hero) {
      canvas.translate(27, 27);
      canvas.scale(0.46);
    }
    switch (shape) {
      case ArtShape.dumbbell:
        _dumbbell(canvas);
      case ArtShape.kettlebell:
        _kettlebell(canvas);
      case ArtShape.stopwatch:
        _stopwatch(canvas);
      case ArtShape.clipboard:
        _clipboard(canvas);
      case ArtShape.pulse:
        _pulse(canvas);
    }
    canvas.restore();
    canvas.restore();
  }

  Paint _line([double w = 5]) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint _fill([double alpha = 0.22]) => Paint()..color = color.withValues(alpha: alpha);

  void _rings(Canvas canvas) {
    const c = Offset(50, 50);
    final box = Rect.fromCircle(center: c, radius: 50);
    canvas.drawCircle(c, 50, Paint()..shader = RadialGradient(colors: [color.withValues(alpha: 0.26), color.withValues(alpha: 0)]).createShader(box));
    canvas.drawCircle(
      c,
      45,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = SweepGradient(colors: [color.withValues(alpha: 0), color.withValues(alpha: 0.9), color.withValues(alpha: 0)], stops: const [0.05, 0.45, 0.85]).createShader(box),
    );
    canvas.drawCircle(
      c,
      37,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..shader = SweepGradient(colors: [color.withValues(alpha: 0.55), color.withValues(alpha: 0.04), color.withValues(alpha: 0.55)]).createShader(box),
    );
    canvas.drawCircle(c, 29, _fill(0.10));
    canvas.drawCircle(c, 29, _line(0.9)..color = color.withValues(alpha: 0.35));
    for (final (deg, r, dot) in [(205.0, 45.0, 2.2), (318.0, 45.0, 1.5), (72.0, 37.0, 1.7)]) {
      final a = deg * math.pi / 180;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * r, dot, Paint()..color = color);
    }
  }

  void _dumbbell(Canvas canvas) {
    canvas.save();
    canvas.translate(50, 50);
    canvas.rotate(-0.38);
    canvas.translate(-50, -50);
    canvas.drawLine(const Offset(7, 50), const Offset(93, 50), _line(5));
    for (final (rect, alpha) in [
      (const Rect.fromLTRB(13, 36, 22, 64), 0.16),
      (const Rect.fromLTRB(22, 28, 33, 72), 0.34),
      (const Rect.fromLTRB(67, 28, 78, 72), 0.34),
      (const Rect.fromLTRB(78, 36, 87, 64), 0.16),
    ]) {
      final r = RRect.fromRectAndRadius(rect, const Radius.circular(3.5));
      // Hide the bar behind the plate, then tint and outline it.
      canvas.drawRRect(r, Paint()..blendMode = BlendMode.clear);
      canvas.drawRRect(r, _fill(alpha));
      canvas.drawRRect(r, _line(3.6));
    }
    canvas.restore();
  }

  void _kettlebell(Canvas canvas) {
    final handle = Path()
      ..moveTo(33, 46)
      ..cubicTo(22, 12, 78, 12, 67, 46);
    canvas.drawPath(handle, _line(6));
    const c = Offset(50, 63);
    canvas.drawCircle(c, 27, Paint()..blendMode = BlendMode.clear);
    canvas.drawCircle(c, 27, _fill(0.24));
    canvas.drawCircle(c, 27, _line(4.5));
    canvas.drawArc(Rect.fromCircle(center: c, radius: 18), math.pi * 1.08, math.pi * 0.34, false, _line(3)..color = color.withValues(alpha: 0.7));
    canvas.drawLine(const Offset(40, 92), const Offset(60, 92), _line(4));
  }

  void _stopwatch(Canvas canvas) {
    const c = Offset(50, 57);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(42, 10, 58, 19), const Radius.circular(3)), _line(4));
    canvas.drawLine(const Offset(50, 19), const Offset(50, 27), _line(5));
    canvas.drawLine(const Offset(74, 30), const Offset(80, 24), _line(5));
    canvas.drawCircle(c, 30, _fill(0.20));
    canvas.drawCircle(c, 30, _line(4.5));
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * 21, c + d * 24, _line(2.6)..color = color.withValues(alpha: 0.75));
    }
    canvas.drawLine(c, const Offset(62, 43), _line(4));
    canvas.drawCircle(c, 3.6, Paint()..color = color);
  }

  void _clipboard(Canvas canvas) {
    final board = RRect.fromRectAndRadius(const Rect.fromLTRB(23, 17, 77, 90), const Radius.circular(8));
    canvas.drawRRect(board, _fill(0.18));
    canvas.drawRRect(board, _line(4.5));
    final clip = RRect.fromRectAndRadius(const Rect.fromLTRB(38, 9, 62, 24), const Radius.circular(5));
    canvas.drawRRect(clip, Paint()..blendMode = BlendMode.clear);
    canvas.drawRRect(clip, _fill(0.5));
    canvas.drawRRect(clip, _line(4));
    for (final (y, done) in [(40.0, true), (56.0, true), (72.0, false)]) {
      if (done) {
        canvas.drawPath(
          Path()
            ..moveTo(32, y)
            ..lineTo(35.5, y + 4)
            ..lineTo(42, y - 4),
          _line(3.4),
        );
      } else {
        canvas.drawCircle(Offset(37, y), 3.4, _line(2.6)..color = color.withValues(alpha: 0.7));
      }
      canvas.drawLine(Offset(49, y), Offset(done ? 68 : 62, y), _line(3.4)..color = color.withValues(alpha: done ? 0.85 : 0.5));
    }
  }

  void _pulse(Canvas canvas) {
    canvas.drawLine(const Offset(8, 50), const Offset(92, 50), _line(2)..color = color.withValues(alpha: 0.22));
    final p = Path()
      ..moveTo(8, 50)
      ..lineTo(28, 50)
      ..lineTo(37, 32)
      ..lineTo(47, 72)
      ..lineTo(58, 20)
      ..lineTo(67, 60)
      ..lineTo(73, 50)
      ..lineTo(88, 50);
    canvas.drawPath(p, _line(5));
    canvas.drawCircle(const Offset(88, 50), 4.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.shape != shape || old.color != color || old.hero != hero || old.t != t;
}
