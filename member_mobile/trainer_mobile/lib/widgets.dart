import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'art.dart';
import 'defaults.dart';
import 'glass.dart';
import 'motion.dart';

/// Tells the screens inside a tab whether their tab is the one on show.
class TabActive extends InheritedWidget {
  const TabActive({super.key, required this.active, required super.child});
  final bool active;

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<TabActive>()?.active ?? true;

  @override
  bool updateShouldNotify(TabActive old) => old.active != active;
}

/// Loads data for a screen.
///
/// * If [remembered] has an answer, it is shown at once and refreshed behind
///   a thin progress line. Skeleton cards only appear on a true first load.
/// * A failed first load shows an error with Try again; a failed refresh keeps
///   the data and says it could not refresh.
/// * Pull to refresh always asks the server.
/// * When its tab is opened again after something was saved elsewhere, it
///   refreshes quietly.
class LoadView<T> extends StatefulWidget {
  const LoadView({super.key, required this.load, required this.builder, this.remembered});
  final Future<T> Function() load;
  final T? Function()? remembered;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;

  @override
  State<LoadView<T>> createState() => _LoadViewState<T>();
}

class _LoadViewState<T> extends State<LoadView<T>> {
  T? _data;
  String? _error;
  int _busy = 0;
  int _seq = 0;
  int _applied = 0;
  int _seenChanges = 0;
  bool _wasActive = false;

  @override
  void initState() {
    super.initState();
    try {
      _data = widget.remembered?.call();
    } catch (_) {
      _data = null;
    }
    _reload(first: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TabActive.of(context);
    if (active && !_wasActive && _seq > 0 && _busy == 0 && (api.changes != _seenChanges || _data == null)) _reload();
    _wasActive = active;
  }

  Future<void> _reload({bool first = false}) async {
    final seq = ++_seq;
    _seenChanges = api.changes;
    if (first) {
      _busy++;
    } else if (mounted) {
      setState(() => _busy++);
    }
    String? error;
    T? data;
    try {
      data = await widget.load();
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Something went wrong. Please try again.';
    }
    if (!mounted) return;
    setState(() {
      _busy--;
      if (seq < _applied) return; // a newer answer is already on screen
      _applied = seq;
      if (error == null) {
        _data = data;
        _error = null;
      } else {
        _error = error;
      }
    });
  }

  Future<void> _pull() {
    api.expire();
    return _reload();
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data == null) {
      if (_busy > 0) return const SkeletonList();
      return ErrorState(message: _error ?? 'Something went wrong.', onRetry: _pull);
    }
    return Stack(children: [
      Positioned.fill(
        child: RefreshIndicator(
          color: FQ.gold,
          backgroundColor: Theme.of(context).colorScheme.surface,
          onRefresh: _pull,
          child: widget.builder(context, data, _reload),
        ),
      ),
      if (_busy > 0) const Positioned(top: 0, left: 0, right: 0, child: RefreshLine()),
      if (_busy == 0 && _error != null)
        Positioned(
          top: 6,
          left: 16,
          right: 16,
          child: Center(child: _StaleBar(message: 'Could not refresh. Showing what we had.', onRetry: _pull)),
        ),
    ]);
  }
}

/// The thin gold line shown while remembered data refreshes. Still under reduced motion.
class RefreshLine extends StatelessWidget {
  const RefreshLine({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Refreshing',
        child: SizedBox(
          height: 2,
          child: reduceMotion(context) ? ColoredBox(color: FQ.gold.withValues(alpha: 0.7)) : const LinearProgressIndicator(minHeight: 2),
        ),
      );
}

class _StaleBar extends StatelessWidget {
  const _StaleBar({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Theme.of(context).dividerColor)),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 12),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.cloud_off_rounded, size: 18, color: FQ.warn(context)),
          const SizedBox(width: Gap.s),
          Flexible(child: Text(message, style: FQText.label)),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ]),
      ),
    );
  }
}

/// A full-screen problem with one way out. [secondary] adds a quieter second action (for example Sign out).
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, required this.onRetry, this.secondaryLabel, this.onSecondary});
  final String message;
  final VoidCallback onRetry;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Gap.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: FadeSlideIn(
              child: GlassCard(
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Icon(Icons.cloud_off_rounded, size: 36, color: FQ.mutedOf(context)),
                  const SizedBox(height: Gap.m),
                  Text(message, textAlign: TextAlign.center, style: FQText.body),
                  const SizedBox(height: Gap.l),
                  GoldButton(label: 'Try again', onPressed: onRetry),
                  if (secondaryLabel != null) ...[
                    const SizedBox(height: Gap.xs),
                    TextButton(onPressed: onSecondary, child: Text(secondaryLabel!)),
                  ],
                ]),
              ),
            ),
          ),
        ),
      );
}

/// Branded wait screen for app start and the consent check.
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Semantics(
            label: 'Loading Fitcheq',
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const HeroArt(size: 132, pulse: true),
              const SizedBox(height: Gap.l),
              const ExcludeSemantics(child: Text('Fitcheq', style: FQText.display)),
              const SizedBox(height: Gap.l),
              const SizedBox(width: 120, child: RefreshLine()),
            ]),
          ),
        ),
      );
}

/// Placeholder cards with a moving highlight, shown on a first load.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key});

  @override
  Widget build(BuildContext context) {
    Widget card(List<double> lines) => Padding(
          padding: const EdgeInsets.only(bottom: Gap.m),
          child: GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Shimmer(width: 120, height: 16),
              for (final w in lines) ...[const SizedBox(height: 12), FractionallySizedBox(widthFactor: w, child: const Shimmer())],
            ]),
          ),
        );
    return Semantics(
      label: 'Loading',
      liveRegion: true,
      child: PageList(
        scrollable: false,
        stagger: false,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 12, 4, 18),
            child: Align(alignment: AlignmentDirectional.centerStart, child: Shimmer(width: 170, height: 26)),
          ),
          card(const [0.9, 0.6]),
          card(const [0.8, 0.95, 0.5]),
          card(const [0.7, 0.85]),
        ],
      ),
    );
  }
}

/// The scrolling column every screen uses: 16 px gutters, content centred and
/// at most 560 px wide, and bottom padding that clears the frosted tab bar.
class PageList extends StatelessWidget {
  const PageList({super.key, required this.children, this.scrollable = true, this.stagger = true, this.top = Gap.s});
  final List<Widget> children;
  final bool scrollable;
  final bool stagger;
  final double top;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return LayoutBuilder(
      builder: (context, box) {
        final side = math.max(Gap.l, (box.maxWidth - Gap.maxContent) / 2);
        return ListView(
          padding: EdgeInsets.fromLTRB(side, top, side, Gap.xl + bottom),
          physics: scrollable ? const AlwaysScrollableScrollPhysics() : const NeverScrollableScrollPhysics(),
          children: stagger ? staggerIn(children) : children,
        );
      },
    );
  }
}

/// The standard gap between two cards.
const cardGap = SizedBox(height: Gap.m);

/// Wraps each card in a staggered entrance. Spacers are left alone.
List<Widget> staggerIn(List<Widget> children) {
  var i = 0;
  return [for (final c in children) c is SizedBox ? c : FadeSlideIn(index: i++, child: c)];
}

/// A card heading: a gold icon, the title, and an optional chip or action at the end.
class CardHeading extends StatelessWidget {
  const CardHeading(this.title, {super.key, this.icon, this.trailing});
  final String title;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(children: [
        ExcludeSemantics(child: Container(width: 3, height: 18, decoration: BoxDecoration(color: FQ.goldInk(context), borderRadius: BorderRadius.circular(2)))),
        const SizedBox(width: 10),
        if (icon != null) ...[ExcludeSemantics(child: Icon(icon, size: 20, color: FQ.goldInk(context))), const SizedBox(width: 8)],
        Expanded(child: Semantics(header: true, child: Text(title, style: FQText.heading.copyWith(letterSpacing: 0.2)))),
        if (trailing != null) ...[const SizedBox(width: Gap.s), trailing!],
      ]);
}

/// An illustrated "nothing here yet" message for a whole card or screen.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.art, required this.title, required this.message});
  final Widget art;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: Gap.s),
        child: Column(children: [
          art,
          const SizedBox(height: Gap.m),
          Text(title, textAlign: TextAlign.center, style: FQText.heading),
          const SizedBox(height: Gap.xs),
          Text(message, textAlign: TextAlign.center, style: FQText.body.copyWith(color: Theme.of(context).hintColor)),
        ]),
      );
}

/// A neutral one-liner with an icon, for a section inside a card that has nothing to show.
class QuietLine extends StatelessWidget {
  const QuietLine(this.icon, this.text, {super.key});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).hintColor;
    return Padding(
      padding: const EdgeInsets.only(top: Gap.m),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ExcludeSemantics(child: Icon(icon, size: 20, color: muted)),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: FQText.body.copyWith(color: muted))),
      ]),
    );
  }
}

/// General default content (tips), clearly labelled as general guidance.
class GuidanceCard extends StatelessWidget {
  const GuidanceCard({super.key, required this.title, required this.tips, this.icon = Icons.lightbulb_outline_rounded});
  final String title;
  final List<Tip> tips;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).hintColor;
    final gold = FQ.goldInk(context);
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardHeading(title, icon: icon),
        const SizedBox(height: Gap.s),
        const StatusChip('General guidance', tone: Tone.neutral, icon: Icons.info_outline_rounded),
        for (final t in tips)
          Padding(
            padding: const EdgeInsets.only(top: Gap.m),
            child: MergeSemantics(
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ExcludeSemantics(
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: gold.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
                    child: Icon(t.icon, size: 20, color: gold),
                  ),
                ),
                const SizedBox(width: Gap.m),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.title, style: FQText.body.copyWith(fontWeight: FontWeight.w700)),
                    Text(t.body, style: FQText.label.copyWith(color: muted, fontWeight: FontWeight.w400, height: 1.35)),
                  ]),
                ),
              ]),
            ),
          ),
        const SizedBox(height: Gap.m),
        Text(guidanceNote, style: FQText.caption.copyWith(color: muted)),
      ]),
    );
  }
}

/// A screen title that sits on the glow, with an optional subtitle.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, Gap.s, 4, Gap.m),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Semantics(header: true, child: Text(title, style: FQText.display.copyWith(letterSpacing: -0.5))),
          if (subtitle != null && subtitle!.isNotEmpty) Text(subtitle!, style: FQText.body.copyWith(color: Theme.of(context).hintColor)),
        ]),
      );
}

enum Tone { good, warn, bad, neutral, gold }

Color toneColor(BuildContext context, Tone tone) => switch (tone) {
      Tone.good => FQ.good(context),
      Tone.warn => FQ.warn(context),
      Tone.bad => FQ.bad(context),
      Tone.neutral => FQ.mutedOf(context),
      Tone.gold => FQ.goldInk(context),
    };

/// A small labelled status. The colour never stands alone: there is always a word and an icon.
class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {super.key, required this.tone, this.icon});
  final String label;
  final Tone tone;
  final IconData? icon;

  static const _icons = {
    Tone.good: Icons.check_circle_outline_rounded,
    Tone.warn: Icons.schedule_rounded,
    Tone.bad: Icons.error_outline_rounded,
    Tone.neutral: Icons.info_outline_rounded,
    Tone.gold: Icons.star_outline_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final color = toneColor(context, tone);
    return AnimatedContainer(
      duration: motionDuration(context, const Duration(milliseconds: 220)),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withValues(alpha: 0.7))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        ExcludeSemantics(child: Icon(icon ?? _icons[tone], size: 15, color: color)),
        const SizedBox(width: 6),
        Flexible(child: Text(label, style: FQText.label.copyWith(color: color, fontWeight: FontWeight.w700))),
      ]),
    );
  }
}

/// A read-only fact: icon, small label, value underneath. Wraps at any width.
class InfoRow extends StatelessWidget {
  const InfoRow(this.icon, this.label, this.value, {super.key, this.trailing});
  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).hintColor;
    return Padding(
      padding: const EdgeInsets.only(top: Gap.m),
      child: MergeSemantics(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 2), child: ExcludeSemantics(child: Icon(icon, size: 20, color: muted))),
          const SizedBox(width: Gap.m),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: FQText.caption.copyWith(color: muted)),
              Text(value, style: FQText.body.copyWith(fontWeight: FontWeight.w600)),
            ]),
          ),
          if (trailing != null) ...[const SizedBox(width: Gap.s), trailing!],
        ]),
      ),
    );
  }
}

/// A row that opens something: icon, title, optional subtitle, chevron. At least 56 px high.
class NavRow extends StatelessWidget {
  const NavRow({super.key, required this.icon, required this.title, this.subtitle, required this.onTap, this.tone, this.busy = false, this.chevron = true});
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Tone? tone;
  final bool busy;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).hintColor;
    final color = tone == null ? Theme.of(context).colorScheme.onSurface : toneColor(context, tone!);
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Gap.s, horizontal: Gap.xs),
              child: Row(children: [
                ExcludeSemantics(child: Icon(icon, size: 22, color: tone == null ? FQ.goldInk(context) : color)),
                const SizedBox(width: Gap.m),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(title, style: FQText.body.copyWith(fontWeight: FontWeight.w600, color: color)),
                    if (subtitle != null && subtitle!.isNotEmpty) Text(subtitle!, style: FQText.label.copyWith(color: muted, fontWeight: FontWeight.w400)),
                  ]),
                ),
                if (busy)
                  const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                else if (chevron)
                  ExcludeSemantics(child: Icon(Icons.chevron_right_rounded, color: muted)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

enum TickStatus { todo, done, skipped }

/// One thing to tick off. Tapping the row (or its round check) marks it done,
/// tapping again clears it. "Skip" is the quiet second action on the right.
/// The parent flips [status] straight away, so the feedback is instant.
class TickTile extends StatelessWidget {
  const TickTile({
    super.key,
    required this.title,
    this.overline,
    this.meta,
    this.details,
    required this.status,
    required this.doneLabel,
    required this.onToggle,
    required this.onSkip,
  });
  final String title;
  final String? overline;
  final String? meta;
  final String? details;
  final TickStatus status;

  /// The word shown once it is ticked, e.g. "Done" or "Had it".
  final String doneLabel;
  final VoidCallback onToggle;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).hintColor;
    final done = status == TickStatus.done, skipped = status == TickStatus.skipped;
    final stateWord = done ? doneLabel : (skipped ? 'Skipped' : 'Not done yet');
    final duration = motionDuration(context, const Duration(milliseconds: 220));
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Semantics(
          button: true,
          checked: done,
          label: [?overline, title, ?meta, stateWord].join(', '),
          excludeSemantics: true,
          onTapHint: done ? 'clear' : 'mark as ${doneLabel.toLowerCase()}',
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              done ? HapticFeedback.selectionClick() : HapticFeedback.lightImpact();
              onToggle();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _TickCircle(status: status),
                const SizedBox(width: Gap.s),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (overline != null) Text(overline!, style: FQText.label.copyWith(color: muted)),
                      AnimatedDefaultTextStyle(
                        duration: duration,
                        style: DefaultTextStyle.of(context).style.merge(FQText.body).copyWith(fontWeight: FontWeight.w600, color: skipped ? muted : null),
                        child: Text(title),
                      ),
                      if (details != null && details!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(details!, style: FQText.body.copyWith(color: skipped ? muted : null))),
                      if (meta != null) Text(meta!, style: FQText.label.copyWith(color: muted, fontWeight: FontWeight.w400)),
                      AnimatedSize(
                        duration: duration,
                        curve: Curves.easeOut,
                        alignment: AlignmentDirectional.topStart,
                        child: status == TickStatus.todo
                            ? const SizedBox(width: double.infinity)
                            : Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(children: [
                                  Icon(done ? Icons.check_rounded : Icons.remove_rounded, size: 16, color: done ? FQ.good(context) : muted),
                                  const SizedBox(width: 4),
                                  Flexible(child: Text(stateWord, style: FQText.label.copyWith(color: done ? FQ.good(context) : muted, fontWeight: FontWeight.w700))),
                                ]),
                              ),
                      ),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
      TextButton(
        style: TextButton.styleFrom(foregroundColor: muted, padding: const EdgeInsets.symmetric(horizontal: Gap.s)),
        onPressed: () {
          HapticFeedback.selectionClick();
          onSkip();
        },
        child: Text(skipped ? 'Undo' : 'Skip', semanticsLabel: skipped ? 'Undo skip: $title' : 'Skip: $title'),
      ),
    ]);
  }
}

/// The round check. It fills green and pops slightly when it becomes done.
class _TickCircle extends StatefulWidget {
  const _TickCircle({required this.status});
  final TickStatus status;

  @override
  State<_TickCircle> createState() => _TickCircleState();
}

class _TickCircleState extends State<_TickCircle> with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.18).chain(CurveTween(curve: Curves.easeOut)), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1.18, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)), weight: 60),
  ]).animate(_pop);

  @override
  void didUpdateWidget(_TickCircle old) {
    super.didUpdateWidget(old);
    if (widget.status == TickStatus.done && old.status != TickStatus.done && !reduceMotion(context)) _pop.forward(from: 0);
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final done = widget.status == TickStatus.done, skipped = widget.status == TickStatus.skipped;
    final good = FQ.good(context);
    final muted = Theme.of(context).hintColor;
    return SizedBox.square(
      dimension: 48,
      child: Center(
        child: ScaleTransition(
          scale: _scale,
          child: AnimatedContainer(
            duration: motionDuration(context, const Duration(milliseconds: 220)),
            curve: Curves.easeOut,
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? good : Colors.transparent,
              border: Border.all(color: done ? good : (skipped ? muted.withValues(alpha: 0.6) : muted), width: 2),
            ),
            child: done
                ? const Icon(Icons.check_rounded, size: 20, color: Colors.white)
                : (skipped ? Icon(Icons.remove_rounded, size: 18, color: muted) : null),
          ),
        ),
      ),
    );
  }
}

/// The app's dialog: icon and title, scrollable body, Cancel plus one filled action.
/// Fits a 320 px phone (16 px inset) and never grows wider than 440 px.
class FqDialog extends StatelessWidget {
  const FqDialog({
    super.key,
    required this.icon,
    required this.title,
    required this.children,
    required this.primaryLabel,
    required this.onPrimary,
    this.busy = false,
    this.busyLabel = 'Saving...',
    this.cancelLabel = 'Cancel',
    this.tone,
  });
  final IconData icon;
  final String title;
  final List<Widget> children;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final bool busy;
  final String busyLabel;
  final String cancelLabel;
  final Tone? tone;

  @override
  Widget build(BuildContext context) {
    final accent = tone == null ? FQ.goldInk(context) : toneColor(context, tone!);
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.xl),
      scrollable: true,
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      title: Row(children: [
        ExcludeSemantics(child: Icon(icon, color: accent)),
        const SizedBox(width: Gap.m),
        Expanded(child: Text(title)),
      ]),
      content: SizedBox(
        width: 400,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: children),
      ),
      actions: [
        TextButton(onPressed: busy ? null : () => Navigator.pop(context, false), child: Text(cancelLabel)),
        FilledButton(onPressed: busy ? null : onPrimary, child: Text(busy ? busyLabel : primaryLabel)),
      ],
    );
  }
}

/// An error under a field or button: icon plus sentence, announced as an error.
class ErrorText extends StatelessWidget {
  const ErrorText(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    final bad = FQ.bad(context);
    return Padding(
      padding: const EdgeInsets.only(top: Gap.m),
      child: Semantics(
        liveRegion: true,
        label: 'Error: $message',
        excludeSemantics: true,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.error_outline_rounded, size: 18, color: bad),
          const SizedBox(width: 6),
          Expanded(child: Text(message, style: FQText.label.copyWith(color: bad))),
        ]),
      ),
    );
  }
}

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
