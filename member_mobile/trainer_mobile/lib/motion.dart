import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Shared motion pieces. Everything here is finite (except [Shimmer], which
/// only runs while something is loading), uses animation controllers rather
/// than timers, and renders its final state straight away when the OS asks
/// for reduced motion.
bool reduceMotion(BuildContext context) => MediaQuery.maybeOf(context)?.disableAnimations ?? false;

/// Zero when the OS asks for reduced motion, so implicit animations jump.
Duration motionDuration(BuildContext context, Duration d) => reduceMotion(context) ? Duration.zero : d;

/// Entrance: fades in while sliding up [offset] pixels. [index] staggers
/// siblings so a list of cards arrives one after another.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 12,
    this.duration = const Duration(milliseconds: 350),
    this.stagger = const Duration(milliseconds: 55),
  });
  final Widget child;
  final int index;
  final double offset;
  final Duration duration;
  final Duration stagger;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final CurvedAnimation _t;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    // The delay is part of one controller's timeline, so no Timer is needed.
    final delay = widget.stagger * widget.index.clamp(0, 5);
    final total = delay + widget.duration;
    _c = AnimationController(vsync: this, duration: total);
    final begin = total.inMicroseconds == 0 ? 0.0 : delay.inMicroseconds / total.inMicroseconds;
    _t = CurvedAnimation(parent: _c, curve: Interval(begin, 1, curve: Curves.easeOutCubic));
  }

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
    return FadeTransition(
      opacity: _t,
      child: AnimatedBuilder(
        animation: _t,
        builder: (context, child) => Transform.translate(offset: Offset(0, (1 - _t.value) * widget.offset), child: child),
        child: widget.child,
      ),
    );
  }
}

/// Shrinks its child a little while a finger is down, with a light haptic on
/// release. It listens to raw pointers, so it can wrap a button without
/// taking the tap away from it. Give [onTap] to make a plain card tappable.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.enabled = true, this.scale = 0.97, this.haptic = true});
  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;
  final double scale;
  final bool haptic;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  Offset _origin = Offset.zero;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && _down;
    Widget child = AnimatedScale(
      scale: active ? widget.scale : 1,
      duration: motionDuration(context, const Duration(milliseconds: 110)),
      curve: Curves.easeOut,
      child: widget.child,
    );
    if (widget.onTap != null) {
      child = Semantics(
        button: true,
        enabled: widget.enabled,
        child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: widget.enabled ? widget.onTap : null, child: child),
      );
    }
    return Listener(
      onPointerDown: (e) {
        _origin = e.position;
        _set(true);
      },
      // A drag (scrolling the list) is not a press.
      onPointerMove: (e) {
        if (_down && (e.position - _origin).distance > 12) _set(false);
      },
      onPointerUp: (_) {
        if (_down && widget.enabled && widget.haptic) HapticFeedback.selectionClick();
        _set(false);
      },
      onPointerCancel: (_) => _set(false),
      child: child,
    );
  }
}

/// A number that counts up from zero, and from its old value when it changes.
/// [finalText] replaces the formatted number once the count has finished, for
/// values whose exact text matters (for example "72.5 kg").
class AnimatedCount extends StatelessWidget {
  const AnimatedCount(
    this.value, {
    super.key,
    this.fractionDigits = 0,
    this.prefix = '',
    this.suffix = '',
    this.finalText,
    this.style,
    this.duration = const Duration(milliseconds: 700),
  });
  final num value;
  final int fractionDigits;
  final String prefix;
  final String suffix;
  final String? finalText;
  final TextStyle? style;
  final Duration duration;

  String _format(double v) => '$prefix${v.toStringAsFixed(fractionDigits)}$suffix';

  @override
  Widget build(BuildContext context) {
    final end = value.toDouble();
    final endText = finalText ?? _format(end);
    // Fixed-width digits stop the text from jittering while it counts.
    final textStyle = (style ?? const TextStyle()).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    if (reduceMotion(context)) return Text(endText, style: textStyle);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: end),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(v == end ? endText : _format(v), style: textStyle, semanticsLabel: endText),
    );
  }
}

/// A rounded progress bar that grows from empty to [value] (0 to 1).
class AnimatedBar extends StatelessWidget {
  const AnimatedBar({super.key, required this.value, this.height = 8, this.color, this.duration = const Duration(milliseconds: 800)});
  final double value;
  final double height;
  final Color? color;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fill = color ?? scheme.primary;
    final end = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    Widget bar(double v) => ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: ColoredBox(
              color: scheme.onSurface.withValues(alpha: 0.12),
              child: FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: v,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(height),
                    gradient: LinearGradient(colors: [fill.withValues(alpha: 0.75), fill]),
                  ),
                ),
              ),
            ),
          ),
        );
    if (reduceMotion(context)) return ExcludeSemantics(child: bar(end));
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: end),
        duration: duration,
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => bar(v),
      ),
    );
  }
}

/// A circular progress ring that sweeps from empty to [value] (0 to 1), with
/// an optional [child] in the middle.
class AnimatedRing extends StatelessWidget {
  const AnimatedRing({super.key, required this.value, this.size = 64, this.strokeWidth = 7, this.color, this.child, this.duration = const Duration(milliseconds: 900)});
  final double value;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Widget? child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fill = color ?? scheme.primary;
    final track = scheme.onSurface.withValues(alpha: 0.12);
    final end = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    Widget ring(double v) => SizedBox.square(
          dimension: size,
          child: CustomPaint(painter: _RingPainter(v, fill, track, strokeWidth), child: Center(child: child)),
        );
    if (reduceMotion(context)) return ring(end);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: end),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => ring(v),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color, this.track, this.stroke);
  final double value;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: (size.shortestSide - stroke) / 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, p..color = track);
    if (value > 0) canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, p..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color || old.track != track || old.stroke != stroke;
}

/// A skeleton block with a moving highlight, shown while content loads.
/// The highlight stands still when the OS asks for reduced motion.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, this.width, this.height = 14, this.radius = 8});
  final double? width;
  final double height;
  final double radius;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final base = ink.withValues(alpha: 0.09);
    final glow = ink.withValues(alpha: 0.20);
    final still = reduceMotion(context);
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final s = -2 + 4 * _c.value;
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              color: still ? base : null,
              gradient: still ? null : LinearGradient(begin: Alignment(s - 1, 0), end: Alignment(s + 1, 0), colors: [base, glow, base]),
            ),
          );
        },
      ),
    );
  }
}

/// A short burst of gold sparks over [child], played once each time [trigger]
/// changes to a new non-zero value. Under reduced motion nothing moves.
class CelebrationBurst extends StatefulWidget {
  const CelebrationBurst({super.key, required this.trigger, required this.child, this.color = const Color(0xFFE9C447)});
  final int trigger;
  final Widget child;
  final Color color;

  @override
  State<CelebrationBurst> createState() => _CelebrationBurstState();
}

class _CelebrationBurstState extends State<CelebrationBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didUpdateWidget(CelebrationBurst old) {
    super.didUpdateWidget(old);
    if (widget.trigger != old.trigger && widget.trigger != 0 && !reduceMotion(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        foregroundPainter: _BurstPainter(_c, widget.color),
        child: widget.child,
      );
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.t, this.color) : super(repaint: t);
  final Animation<double> t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    if (v <= 0 || v >= 1) return;
    final origin = Offset(size.width / 2, size.height / 2);
    final reach = math.max(size.width, size.height) * 0.55;
    final ease = Curves.easeOutCubic.transform(v);
    final fade = (1 - v) * (1 - v);
    final p = Paint()..style = PaintingStyle.fill;
    const count = 22;
    for (var i = 0; i < count; i++) {
      // Fixed pseudo-random spread, so the burst looks the same every time.
      final angle = (i / count) * math.pi * 2 + (i.isEven ? 0.21 : -0.13);
      final far = reach * (0.45 + 0.55 * ((i * 37) % 10) / 10);
      final at = origin + Offset(math.cos(angle), math.sin(angle) * 0.7) * (far * ease) + Offset(0, 26 * v * v);
      p.color = (i % 3 == 0 ? Colors.white : color).withValues(alpha: fade);
      canvas.drawCircle(at, i % 4 == 0 ? 3.5 : 2.5, p);
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.color != color;
}
