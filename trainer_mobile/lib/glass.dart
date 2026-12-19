import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// Fitcheq "Graphite & Gold" tokens plus a glass layer, matching the web apps.
/// Glass is >= 64% opaque so text keeps contrast. When the OS asks for higher
/// contrast, every glass surface becomes solid.
class FQ {
  static const gold = Color(0xFFE9C447);
  static const onGold = Color(0xFF100D05);
  static const graphite = Color(0xFF0D0D0F);
  static const canvas = Color(0xFF0D0D0F);
  static const surfaceDark = Color(0xFF202023);
  static const panel = Color(0xFF202023);
  static const edge = Color(0xFF323237);
  static const ink = Color(0xFFF7F7F8);
  static const muted = Color(0xFFA6A8B2);
  static const goldTop = Color(0xFFEAC54D);
  static const goldBottom = Color(0xFFBD8E15);
  static const onGoldDark = Color(0xFF100D05);
  /// Card shadow from the console: 0 2 4 #0006, 0 12 28 -10 #000c.
  static const cardShadow = [
    BoxShadow(color: Color(0x66000000), blurRadius: 4, offset: Offset(0, 2)),
    BoxShadow(color: Color(0xCC000000), blurRadius: 28, spreadRadius: -10, offset: Offset(0, 12)),
  ];
  static const surfaceLight = Color(0xFFFFFFFF);
  static const bgLight = Color(0xFFF7F7FA);

  static const good = Color(0xFF2E9E50);
  static const warn = Color(0xFFD08A12);
  static const bad = Color(0xFFC7382F);
  static const info = Color(0xFF6B7BB5);

  /// A status colour adjusted so it reads as text on the current theme.
  static Color statusInk(BuildContext context, Color c) => Theme.of(context).brightness == Brightness.dark ? Color.lerp(c, Colors.white, 0.45)! : Color.lerp(c, Colors.black, 0.25)!;

  /// Gold for small text and icons: the brand gold on dark, a deeper one on light so it stays readable.
  static Color goldInk(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? gold : _goldInkLight;
}

const _goldInkLight = Color(0xFF7A5A06);

ThemeData fitcheqTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: FQ.gold, brightness: b).copyWith(
    primary: FQ.gold,
    onPrimary: FQ.onGold,
    surface: dark ? FQ.panel : FQ.surfaceLight,
    onSurface: dark ? FQ.ink : null,
    onSurfaceVariant: dark ? FQ.muted : null,
    outline: dark ? FQ.edge : null,
    outlineVariant: dark ? FQ.edge : null,
    surfaceContainerHighest: dark ? FQ.panel : null,
    surfaceContainerHigh: dark ? FQ.panel : null,
    surfaceContainer: dark ? FQ.panel : null,
    surfaceContainerLow: dark ? FQ.panel : null,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    hintColor: dark ? FQ.muted : null,
    canvasColor: dark ? FQ.canvas : null,
    scaffoldBackgroundColor: Colors.transparent,
    fontFamily: 'Inter',
    // Bright gold is unreadable as text on the light theme, so text-style buttons use a deeper gold there.
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: dark ? null : _goldInkLight, minimumSize: const Size(48, 48))),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.onSurface,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(color: dark ? FQ.edge : const Color(0x40171717)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
    dividerTheme: DividerThemeData(color: dark ? FQ.edge : const Color(0x1F171717)),
    dialogTheme: DialogThemeData(
      backgroundColor: dark ? FQ.panel : FQ.surfaceLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: dark ? FQ.edge : const Color(0x14171717))),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: dark ? FQ.panel : FQ.surfaceLight,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? FQ.canvas : FQ.surfaceLight.withValues(alpha: 0.55),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: dark ? FQ.edge : const Color(0x29171717)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: FQ.gold, width: 2),
      ),
    ),
  );
}

/// Soft gold and blue glow behind the glass, the colour the blur picks up.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Dark is the flat console canvas with only a faint gold glow at the top.
    return ColoredBox(
      color: dark ? FQ.canvas : FQ.bgLight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-0.9, -1.0),
            radius: 1.3,
            colors: [FQ.gold.withValues(alpha: dark ? 0.06 : 0.30), Colors.transparent],
          ),
        ),
        child: light(dark, child),
      ),
    );
  }

  static Widget light(bool dark, Widget child) {
    if (dark) return child;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(1.0, 0.7),
          radius: 1.2,
          colors: [const Color(0xFF6E8CFF).withValues(alpha: 0.16), Colors.transparent],
        ),
      ),
      child: child,
    );
  }
}

/// A frosted, glossy card. Blur only here, on top-level surfaces.
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.radius = 16});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final solid = MediaQuery.highContrastOf(context);
    final shape = BorderRadius.circular(radius);
    if (dark) {
      // Console card: panel fill, 1px edge, soft shadow and a faint inner top highlight.
      return Container(
        decoration: BoxDecoration(borderRadius: shape, color: FQ.panel, border: Border.all(color: FQ.edge), boxShadow: FQ.cardShadow),
        child: ClipRRect(
          borderRadius: shape,
          child: Stack(children: [
            Positioned(top: 0, left: 0, right: 0, height: 1, child: ColoredBox(color: Colors.white.withValues(alpha: 0.043))),
            Padding(padding: padding, child: child),
          ]),
        ),
      );
    }
    final fill = FQ.surfaceLight.withValues(alpha: solid ? 1 : 0.72);
    final box = Container(
      decoration: BoxDecoration(
        borderRadius: shape,
        color: fill,
        border: Border.all(color: const Color(0xB3FFFFFF)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 30, offset: const Offset(0, 10))],
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          gradient: solid ? null : LinearGradient(begin: Alignment.topLeft, end: const Alignment(0.2, 0.1), colors: [Colors.white.withValues(alpha: 0.45), Colors.transparent]),
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
    if (solid) return box;
    return ClipRRect(borderRadius: shape, child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18), child: box));
  }
}

/// A gym photograph that fills its parent, with the console's dark gradient
/// over it. [asset] is one of the files in assets/images.
class GymPhoto extends StatelessWidget {
  const GymPhoto({super.key, this.asset = loginBackdrop, this.alignment = Alignment.centerLeft, this.strong = false});
  static const loginBackdrop = 'assets/images/login-backdrop.webp';
  static const hero = 'assets/images/gym-hero.webp';
  final String asset;
  final Alignment alignment;

  /// A heavier overlay, for text that sits straight on the photo.
  final bool strong;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Stack(fit: StackFit.expand, children: [
          const ColoredBox(color: Color(0xFF211B14)),
          Image.asset(asset, fit: BoxFit.cover, alignment: alignment, gaplessPlayback: true, errorBuilder: (_, _, _) => const SizedBox.shrink()),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: strong ? const [Color(0x99090909), Color(0x80090909), Color(0xE6090909)] : const [Color(0x33090909), Color(0x12090909), Color(0x99090909)],
                stops: const [0, 0.45, 1],
              ),
            ),
          ),
        ]),
      );
}

/// Full-screen photo behind a screen, as on the console login.
class PhotoBackdrop extends StatelessWidget {
  const PhotoBackdrop({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [const GymPhoto(), child]);
}

/// A rounded card whose background is the gym photo; content is always light on dark.
class PhotoCard extends StatelessWidget {
  const PhotoCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.asset = GymPhoto.hero});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final String asset;
  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(16);
    return Container(
      decoration: BoxDecoration(borderRadius: shape, border: Border.all(color: FQ.edge), boxShadow: FQ.cardShadow),
      child: ClipRRect(
        borderRadius: shape,
        child: Stack(children: [
          Positioned.fill(child: GymPhoto(asset: asset, strong: true)),
          Theme(data: fitcheqTheme(Brightness.dark), child: DefaultTextStyle.merge(style: const TextStyle(color: FQ.ink), child: Padding(padding: padding, child: child))),
        ]),
      ),
    );
  }
}

/// Gold glass button: gloss highlight on top, dark text for contrast. It dips
/// slightly while pressed, and shows a tick for a moment each time
/// [successTick] goes up (use it to confirm a save).
class GoldButton extends StatefulWidget {
  const GoldButton({super.key, required this.label, required this.onPressed, this.busy = false, this.successTick = 0, this.icon});
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool busy;
  final int successTick;

  @override
  State<GoldButton> createState() => _GoldButtonState();
}

class _GoldButtonState extends State<GoldButton> with SingleTickerProviderStateMixin {
  // A controller, not a timer, holds the tick on screen, so nothing is left pending on dispose.
  late final AnimationController _ok = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))
    ..addStatusListener((_) {
      if (mounted) setState(() {});
    });
  bool _down = false;

  @override
  void didUpdateWidget(GoldButton old) {
    super.didUpdateWidget(old);
    if (widget.successTick > old.successTick) _ok.forward(from: 0);
  }

  @override
  void dispose() {
    _ok.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.busy;
    final showOk = _ok.isAnimating && !widget.busy;
    const text = TextStyle(color: FQ.onGold, fontWeight: FontWeight.w700, fontSize: 16);
    return AnimatedScale(
      scale: _down && enabled && !reduceMotion(context) ? 0.97 : 1,
      duration: motionDuration(context, const Duration(milliseconds: 120)),
      curve: Curves.easeOut,
      child: AnimatedOpacity(
        opacity: enabled ? 1 : 0.55,
        duration: motionDuration(context, const Duration(milliseconds: 160)),
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [FQ.goldTop, FQ.goldBottom]),
              boxShadow: [BoxShadow(color: FQ.gold.withValues(alpha: 0.22), blurRadius: 14, offset: const Offset(0, 4))],
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: enabled ? widget.onPressed : null,
              onHighlightChanged: (v) => setState(() => _down = v),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: motionDuration(context, const Duration(milliseconds: 180)),
                    child: widget.busy
                        ? const SizedBox(key: ValueKey('busy'), width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: FQ.onGold))
                        : showOk
                            ? const Row(key: ValueKey('ok'), mainAxisSize: MainAxisSize.min, children: [
                                Icon(Icons.check_circle, color: FQ.onGold, size: 20),
                                SizedBox(width: 8),
                                Text('Saved', style: text),
                              ])
                            : Padding(
                                key: ValueKey(widget.label),
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  if (widget.icon != null) ...[Icon(widget.icon, color: FQ.onGold, size: 20), const SizedBox(width: 8)],
                                  Flexible(child: Text(widget.label, style: text, maxLines: 1, overflow: TextOverflow.ellipsis)),
                                ]),
                              ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Frosted bottom bar for the tab navigation.
class GlassBar extends StatelessWidget {
  const GlassBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final solid = MediaQuery.highContrastOf(context);
    final bar = DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? FQ.panel : FQ.surfaceLight.withValues(alpha: solid ? 1 : 0.72),
        border: Border(top: BorderSide(color: dark ? FQ.edge : const Color(0xB3FFFFFF))),
      ),
      child: child,
    );
    return solid || dark ? bar : ClipRect(child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18), child: bar));
  }
}
