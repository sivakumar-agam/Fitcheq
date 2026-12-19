import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'art.dart';
import 'glass.dart';
import 'motion.dart';

/// Content never grows wider than this, so tablets do not get stretched cards.
const maxContentWidth = 560.0;

/// List padding with a 16 px gutter on phones and centred content on wide screens.
EdgeInsets pagePadding(BuildContext context, {double top = 12, double bottom = 96}) {
  final w = MediaQuery.sizeOf(context).width;
  final side = w > maxContentWidth + 32 ? (w - maxContentWidth) / 2 : 16.0;
  return EdgeInsets.fromLTRB(side, top, side, bottom);
}

/// Loads data and shows it. The first time there are skeleton cards; when
/// [remembered] has an earlier answer it is shown at once and refreshed behind
/// a thin progress line. Errors get a Retry; pull down to refresh.
class LoadView<T> extends StatefulWidget {
  const LoadView({super.key, required this.load, required this.builder, this.remembered});
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;

  /// The last good answer, built from `api.cached(...)`, or null.
  final T? Function()? remembered;

  @override
  State<LoadView<T>> createState() => _LoadViewState<T>();
}

class _LoadViewState<T> extends State<LoadView<T>> {
  T? _data;
  String? _error;
  bool _loading = true;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    try {
      _data = widget.remembered?.call();
    } catch (_) {
      _data = null; // a remembered answer that no longer fits is simply ignored
    }
    _refreshing = _data != null;
    _reload(first: true);
  }

  Future<void> _reload({bool pulled = false, bool first = false}) async {
    if (!first && !pulled && mounted && _data != null && !_refreshing) setState(() => _refreshing = true);
    try {
      final d = await widget.load();
      if (!mounted) return;
      setState(() {
        _data = d;
        _error = null;
        _loading = false;
        _refreshing = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      final hadData = _data != null;
      setState(() {
        _error = e.message;
        _loading = false;
        _refreshing = false;
      });
      if (hadData) toast(context, e.message, kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget child;
    if (_data != null) {
      child = Stack(key: const ValueKey('data'), fit: StackFit.expand, children: [
        RefreshIndicator(
          color: FQ.gold,
          backgroundColor: Theme.of(context).colorScheme.surface,
          onRefresh: () => _reload(pulled: true),
          child: FadeSlideGroup(child: widget.builder(context, _data as T, _reload)),
        ),
        Positioned(top: 0, left: 0, right: 0, child: RefreshLine(active: _refreshing)),
      ]);
    } else if (_loading) {
      child = SkeletonList(key: const ValueKey('loading'), padding: pagePadding(context, top: 16, bottom: 32));
    } else {
      child = Center(
        key: const ValueKey('error'),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: GlassCard(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.cloud_off_outlined, size: 32, color: Theme.of(context).hintColor),
                const SizedBox(height: 10),
                Text(_error ?? 'Something went wrong.', textAlign: TextAlign.center),
                const SizedBox(height: 14),
                GoldButton(
                  label: 'Try again',
                  icon: Icons.refresh,
                  onPressed: () {
                    setState(() => _loading = true);
                    _reload();
                  },
                ),
              ]),
            ),
          ),
        ),
      );
    }
    return AnimatedSwitcher(
      duration: motionDuration(context, const Duration(milliseconds: 260)),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [
        for (final p in previous) IgnorePointer(child: ExcludeSemantics(child: p)),
        ?current,
      ]),
      child: child,
    );
  }
}

/// The thin line at the top of a screen while remembered data is refreshed.
class RefreshLine extends StatelessWidget {
  const RefreshLine({super.key, required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) {
    if (!active) return const SizedBox.shrink();
    return Semantics(
      label: 'Refreshing',
      child: reduceMotion(context)
          ? Container(height: 2, color: FQ.gold.withValues(alpha: 0.7))
          : const LinearProgressIndicator(minHeight: 2, color: FQ.gold, backgroundColor: Colors.transparent),
    );
  }
}

/// Placeholder cards with a shimmer, shown while a screen loads.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.cards = 3, this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 32)});
  final int cards;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      liveRegion: true,
      child: ExcludeSemantics(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: padding,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < cards; i++) ...[
              GlassCard(
                child: Shimmer(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SkeletonBlock(width: i.isEven ? 150 : 110, height: 18),
                    const SizedBox(height: 14),
                    const SkeletonBlock(height: 12),
                    const SizedBox(height: 10),
                    FractionallySizedBox(widthFactor: i.isEven ? 0.7 : 0.85, child: const SkeletonBlock(height: 12)),
                    if (i == 0) ...[const SizedBox(height: 10), const FractionallySizedBox(widthFactor: 0.5, child: SkeletonBlock(height: 12))],
                  ]),
                ),
              ),
              const SizedBox(height: 14),
            ],
          ]),
        ),
      ),
    );
  }
}

/// An illustration with a short message, for lists with nothing in them.
/// [compact] puts the art beside the text; [action] adds one button.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.shape, required this.message, this.size = 96, this.compact = false, this.action});
  final ArtShape shape;
  final String message;
  final double size;
  final bool compact;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(color: Theme.of(context).hintColor);
    if (compact) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(children: [HeroArt(size: 56, shape: shape), const SizedBox(width: 12), Expanded(child: Text(message, style: style))]),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          HeroArt(size: size, shape: shape),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center, style: style),
          if (action != null) ...[const SizedBox(height: 8), action!],
        ]),
      ),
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
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Semantics(header: true, child: Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800))),
          if (subtitle != null) Text(subtitle!, style: TextStyle(color: Theme.of(context).hintColor)),
        ]),
      );
}

/// A card heading: gold icon, title, and an optional count badge and action.
class CardHeading extends StatelessWidget {
  const CardHeading(this.title, {super.key, this.icon, this.count, this.trailing});
  final String title;
  final IconData? icon;
  final int? count;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(children: [
        ExcludeSemantics(child: Container(width: 3, height: 18, margin: const EdgeInsetsDirectional.only(end: 10), decoration: BoxDecoration(color: FQ.gold, borderRadius: BorderRadius.circular(2)))),
        if (icon != null) ...[ExcludeSemantics(child: Icon(icon, size: 22, color: FQ.goldInk(context))), const SizedBox(width: 10)],
        Expanded(child: Semantics(header: true, child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)))),
        if (count != null && count! > 0) ...[const SizedBox(width: 8), CountBadge(count!)],
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ]);
}

/// A small gold pill with a number in it.
class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key});
  final int count;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
        decoration: BoxDecoration(color: FQ.gold.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(99)),
        child: Text('$count', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
      );
}

/// A coloured dot with a label: the only way a status colour is ever shown.
class DotChip extends StatelessWidget {
  const DotChip(this.label, this.color, {super.key, this.icon});
  final String label;
  final Color color;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final ink = FQ.statusInk(context, color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(99), border: Border.all(color: color.withValues(alpha: 0.45))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) Icon(icon, size: 13, color: ink) else Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: ink, fontWeight: FontWeight.w700, fontSize: 12))),
      ]),
    );
  }
}

/// A filter choice: label, optional count and status dot. Gold when selected.
/// The tap area is 48 high even though the pill looks smaller.
class FilterPill extends StatelessWidget {
  const FilterPill({super.key, required this.label, required this.selected, required this.onTap, this.count, this.dot});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final int? count;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final d = motionDuration(context, const Duration(milliseconds: 180));
    return Semantics(
      button: true,
      selected: selected,
      label: count == null ? label : '$label, $count',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!();
              },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Center(
            widthFactor: 1,
            child: AnimatedContainer(
              duration: d,
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                color: selected ? FQ.gold : scheme.onSurface.withValues(alpha: 0.06),
                border: Border.all(color: selected ? FQ.gold : scheme.onSurface.withValues(alpha: 0.2)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (dot != null) ...[
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: dot, shape: BoxShape.circle, border: selected ? Border.all(color: FQ.onGold, width: 1) : null)),
                  const SizedBox(width: 6),
                ],
                Text(label, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: selected ? FQ.onGold : scheme.onSurface)),
                if (count != null) ...[
                  const SizedBox(width: 6),
                  Text('$count', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: selected ? FQ.onGold.withValues(alpha: 0.75) : Theme.of(context).hintColor)),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// A quiet gold action for rows and headings (Remind, Add, Plan).
class TonalButton extends StatelessWidget {
  const TonalButton({super.key, required this.label, required this.onPressed, this.icon});
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final style = TextButton.styleFrom(
      foregroundColor: FQ.goldInk(context),
      backgroundColor: FQ.gold.withValues(alpha: 0.16),
      minimumSize: const Size(48, 40),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      tapTargetSize: MaterialTapTargetSize.padded,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: const TextStyle(fontWeight: FontWeight.w700),
    );
    return icon == null ? TextButton(style: style, onPressed: onPressed, child: Text(label)) : TextButton.icon(style: style, onPressed: onPressed, icon: Icon(icon, size: 18), label: Text(label));
  }
}

/// A labelled figure in a soft tile, for two-column stat grids.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.icon, this.dot});
  final String label;
  final Widget value;
  final IconData? icon;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hint = Theme.of(context).hintColor;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(color: scheme.onSurface.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: scheme.onSurface.withValues(alpha: 0.08))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          if (dot != null) ...[Container(width: 8, height: 8, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)), const SizedBox(width: 6)],
          if (icon != null) ...[Icon(icon, size: 14, color: hint), const SizedBox(width: 6)],
          Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: hint, fontSize: 12))),
        ]),
        const SizedBox(height: 2),
        DefaultTextStyle.merge(style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis, child: value),
      ]),
    );
  }
}

/// Lays children out in [columns] equal columns with a gap (no fixed heights).
class TileGrid extends StatelessWidget {
  const TileGrid({super.key, required this.children, this.columns = 2, this.gap = 8});
  final List<Widget> children;
  final int columns;
  final double gap;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (var i = 0; i < children.length; i += columns) ...[
          if (i > 0) SizedBox(height: gap),
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var j = i; j < i + columns; j++) ...[
                if (j > i) SizedBox(width: gap),
                Expanded(child: j < children.length ? children[j] : const SizedBox.shrink()),
              ],
            ]),
          ),
        ],
      ]);
}

/// A label / value line with a leading icon.
class IconRow extends StatelessWidget {
  const IconRow(this.icon, this.label, this.value, {super.key});
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ExcludeSemantics(child: Icon(icon, size: 20, color: hint)),
        const SizedBox(width: 10),
        Expanded(flex: 4, child: Text(label, style: TextStyle(color: hint))),
        const SizedBox(width: 8),
        Expanded(flex: 6, child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

/// A two-state tick button, e.g. Had / Skipped. Tapping the active one clears it.
/// Its colour eases between states and it pops slightly when it becomes active.
class MarkButton extends StatefulWidget {
  const MarkButton({super.key, required this.label, required this.active, required this.positive, required this.onTap});
  final String label;
  final bool active;
  final bool positive;
  final VoidCallback? onTap;

  @override
  State<MarkButton> createState() => _MarkButtonState();
}

class _MarkButtonState extends State<MarkButton> with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.12).chain(CurveTween(curve: Curves.easeOut)), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1.12, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)), weight: 60),
  ]).animate(_pop);

  @override
  void didUpdateWidget(MarkButton old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active && !reduceMotion(context)) _pop.forward(from: 0);
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.active;
    final color = widget.positive ? FQ.good : FQ.bad;
    final ink = FQ.statusInk(context, color);
    final duration = motionDuration(context, const Duration(milliseconds: 200));
    return Semantics(
      button: true,
      selected: active,
      label: widget.label,
      excludeSemantics: true,
      child: ScaleTransition(
        scale: _scale,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: widget.onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  widget.onTap!();
                },
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: 48, minWidth: 64),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: color.withValues(alpha: active ? 0.18 : 0),
              border: Border.all(color: active ? color : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.25)),
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                AnimatedSize(
                  duration: duration,
                  curve: Curves.easeOut,
                  child: active ? Padding(padding: const EdgeInsetsDirectional.only(end: 6), child: Icon(widget.positive ? Icons.check_rounded : Icons.close_rounded, size: 18, color: ink)) : const SizedBox(height: 18),
                ),
                Text(widget.label, style: TextStyle(fontWeight: FontWeight.w700, color: active ? ink : null)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

enum ToastKind { plain, success, error }

/// A floating snackbar with an icon: a tick for success, a warning for errors.
void toast(BuildContext context, String message, {ToastKind kind = ToastKind.plain}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final icon = switch (kind) { ToastKind.success => Icons.check_circle, ToastKind.error => Icons.error_outline, ToastKind.plain => Icons.info_outline };
  final color = switch (kind) { ToastKind.success => const Color(0xFF6FD08C), ToastKind.error => const Color(0xFFFF8A80), ToastKind.plain => FQ.gold };
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF2A2A2F),
      content: Row(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(message, style: const TextStyle(color: Color(0xFFF7F7F8)))),
      ]),
    ));
}

/// A bottom sheet with a drag handle and a title, for choices and confirmations
/// that should be reachable with one thumb. Never wider than the content width.
Future<T?> showGlassSheet<T>(BuildContext context, {required String title, String? subtitle, required Widget Function(BuildContext context) builder}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: maxContentWidth),
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(ctx).bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Semantics(header: true, child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
          if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(subtitle, style: TextStyle(color: Theme.of(ctx).hintColor))),
          const SizedBox(height: 14),
          builder(ctx),
        ]),
      ),
    ),
  );
}

/// Wide dialogs: a 16 px inset instead of the default 40, so form fields have room on small phones.
const dialogInset = EdgeInsets.symmetric(horizontal: 16, vertical: 24);

/// Dialog and sheet text for a destructive action.
ButtonStyle dangerText(BuildContext context) => TextButton.styleFrom(foregroundColor: FQ.statusInk(context, FQ.bad), minimumSize: const Size(48, 48));

/// A dialog with form fields. [onClosed] runs once the dialog has finished
/// animating away, which is the safe moment to dispose its text controllers
/// (the fields are still on screen while it fades out).
Future<T?> showFormDialog<T>(BuildContext context, {required WidgetBuilder builder, VoidCallback? onClosed}) {
  final route = DialogRoute<T>(context: context, builder: builder, themes: InheritedTheme.capture(from: context, to: Navigator.of(context, rootNavigator: true).context));
  if (onClosed != null) route.completed.whenComplete(onClosed);
  return Navigator.of(context, rootNavigator: true).push(route);
}
