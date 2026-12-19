import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Motion building blocks. Everything here is finite (except [Shimmer], which
/// only runs while something is loading) and collapses to its final state when
/// the OS asks for reduced motion.

/// True when the OS asks apps to avoid animation.
bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// [d], or zero when the OS asks for reduced motion. For implicit animations.
Duration motionDuration(BuildContext context, Duration d) => reduceMotion(context) ? Duration.zero : d;

/// Marks one screenful of [FadeSlideIn] children. Once the first entrance has
/// played, children built later (for example scrolled back into view) appear
/// in place instead of replaying it.
class FadeSlideGroup extends StatefulWidget {
  const FadeSlideGroup({super.key, required this.child});
  final Widget child;

  @override
  State<FadeSlideGroup> createState() => _FadeSlideGroupState();
}

class _FadeSlideGroupState extends State<FadeSlideGroup> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  bool get settled => _c.isCompleted;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: FadeSlideIn.longest)..forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) _c.value = 1;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Staggered entrance: fades in while sliding up 12px. [index] sets the delay.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;

  static const _stepMs = 55;
  static const _maxSteps = 8;
  static const _runMs = 350;
  static const longest = Duration(milliseconds: _stepMs * _maxSteps + _runMs);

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
    // The delay is part of the controller's run, so no timer is ever pending.
    final delay = math.min(math.max(widget.index, 0), FadeSlideIn._maxSteps) * FadeSlideIn._stepMs;
    final total = delay + FadeSlideIn._runMs;
    _c = AnimationController(vsync: this, duration: Duration(milliseconds: total));
    _t = CurvedAnimation(parent: _c, curve: Interval(delay / total, 1, curve: Curves.easeOutCubic));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final skip = reduceMotion(context);
    if (!_started) {
      _started = true;
      final settled = context.findAncestorStateOfType<_FadeSlideGroupState>()?.settled ?? false;
      if (skip || settled) {
        _c.value = 1;
      } else {
        _c.forward();
      }
    } else if (skip) {
      _c.value = 1;
    }
  }

  @override
  void dispose() {
    _t.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _t,
        child: AnimatedBuilder(
          animation: _t,
          builder: (context, child) => Transform.translate(offset: Offset(0, 12 * (1 - _t.value)), child: child),
          child: widget.child,
        ),
      );
}

/// Shrinks its child slightly while a finger is down and gives a light tick on
/// tap. It only listens; the child keeps its own tap handling and semantics.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.scale = 0.97, this.haptic = true});
  final Widget child;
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
    return Listener(
      onPointerDown: (e) {
        _origin = e.position;
        _set(true);
      },
      // A drag is a scroll, not a press.
      onPointerMove: (e) {
        if (_down && (e.position - _origin).distance > 10) _set(false);
      },
      onPointerUp: (_) {
        if (_down && widget.haptic) HapticFeedback.selectionClick();
        _set(false);
      },
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && !reduceMotion(context) ? widget.scale : 1,
        duration: motionDuration(context, const Duration(milliseconds: 120)),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// A number that counts up to [value] (and glides to a new value when it changes).
class AnimatedCount extends StatelessWidget {
  const AnimatedCount(this.value, {super.key, this.style, this.duration = const Duration(milliseconds: 700)});
  final num value;
  final TextStyle? style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final end = value.toDouble();
    final whole = end == end.roundToDouble();
    // Fixed-width digits stop the text from jittering while it counts.
    final style = (this.style ?? const TextStyle()).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    if (reduceMotion(context)) return Text('$value', style: style);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: end),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(v == end ? '$value' : (whole ? '${v.round()}' : v.toStringAsFixed(1)), style: style),
    );
  }
}

/// Runs 0 to 1 once and hands the progress to [builder]. Used to draw charts in.
class AnimatedProgress extends StatelessWidget {
  const AnimatedProgress({super.key, required this.builder, this.duration = const Duration(milliseconds: 650)});
  final Widget Function(BuildContext context, double t) builder;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return builder(context, 1);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => builder(context, t),
    );
  }
}

/// A rounded progress bar that grows from empty to [value] (0 to 1). Decorative:
/// the figure it shows should also be in nearby text.
class AnimatedBar extends StatelessWidget {
  const AnimatedBar({super.key, required this.value, required this.color, this.height = 6, this.trackColor});
  final double value;
  final Color color;
  final double height;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    final end = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    final track = trackColor ?? Theme.of(context).hintColor.withValues(alpha: 0.2);
    Widget bar(double v) => ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(height),
            child: SizedBox(
              height: height,
              child: Stack(fit: StackFit.expand, children: [
                ColoredBox(color: track),
                FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: v,
                  child: DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height))),
                ),
              ]),
            ),
          ),
        );
    if (reduceMotion(context)) return bar(end);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: end),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => bar(v.clamp(0.0, 1.0)),
    );
  }
}

/// A circular progress ring that sweeps from empty to [value] (0 to 1), with
/// an optional [child] in the middle. Decorative: say the figure in text too.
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

/// Sweeps a soft highlight across its child while something loads. Repeats, so
/// only keep it on screen during loading. Static under reduced motion.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;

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
    if (reduceMotion(context)) return widget.child;
    final glow = Colors.white.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.22 : 0.7);
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final x = -1.8 + 3.6 * _c.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment(x - 0.7, 0),
            end: Alignment(x + 0.7, 0),
            colors: [glow.withValues(alpha: 0), glow, glow.withValues(alpha: 0)],
          ).createShader(rect),
          child: child,
        );
      },
    );
  }
}

/// A grey placeholder block for skeleton layouts.
class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock({super.key, this.width, this.height = 14, this.radius = 8});
  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: Theme.of(context).hintColor.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(radius)),
      );
}

/// Like IndexedStack (every child stays alive and keeps its state) but the
/// change cross-fades. Hidden children take no taps, focus or semantics and
/// their animations wait until they are shown.
class FadeIndexedStack extends StatelessWidget {
  const FadeIndexedStack({super.key, required this.index, required this.children, this.duration = const Duration(milliseconds: 220)});
  final int index;
  final List<Widget> children;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      for (var i = 0; i < children.length; i++)
        IgnorePointer(
          ignoring: i != index,
          child: ExcludeFocus(
            excluding: i != index,
            child: ExcludeSemantics(
              excluding: i != index,
              child: AnimatedOpacity(
                opacity: i == index ? 1 : 0,
                duration: motionDuration(context, duration),
                curve: Curves.easeOut,
                // The incoming tab rises a few pixels into place, as in the member app.
                child: AnimatedSlide(
                  offset: i == index ? Offset.zero : const Offset(0, 0.015),
                  duration: motionDuration(context, duration),
                  curve: Curves.easeOutCubic,
                  child: TickerMode(enabled: i == index, child: children[i]),
                ),
              ),
            ),
          ),
        ),
    ]);
  }
}

/// Cross-fades (with a small rise) between keyed children and animates the
/// height change. The outgoing child cannot be tapped while it fades.
class SwapSwitcher extends StatelessWidget {
  const SwapSwitcher({super.key, required this.child, this.duration = const Duration(milliseconds: 240)});
  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final d = motionDuration(context, duration);
    return AnimatedSize(
      duration: d,
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: d,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(a), child: child),
        ),
        layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [
          for (final p in previous) IgnorePointer(child: ExcludeSemantics(child: p)),
          ?current,
        ]),
        child: child,
      ),
    );
  }
}
