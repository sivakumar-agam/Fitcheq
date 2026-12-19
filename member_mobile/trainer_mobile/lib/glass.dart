import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// Fitcheq "Graphite & Gold" tokens plus a glass layer, matching the web apps.
/// Glass is >= 64% opaque so text keeps contrast. When the OS asks for higher
/// contrast, every glass surface becomes solid.
class FQ {
  static const gold = Color(0xFFE9C447);
  static const onGold = Color(0xFF100D05);
  static const goldTop = Color(0xFFEAC54D);
  static const goldBottom = Color(0xFFBD8E15);

  /// Photo overlay used on the login and hero images.
  static const photoOverlay = [Color(0x33090909), Color(0x12090909), Color(0x99090909)];

  /// Canvas: the app background on dark.
  static const graphite = Color(0xFF0D0D0F);

  /// Panel: cards, dialogs and bars on dark.
  static const surfaceDark = Color(0xFF202023);
  static const edge = Color(0xFF323237);
  static const ink = Color(0xFFF7F7F8);
  static const muted = Color(0xFFA6A8B2);

  static const surfaceLight = Color(0xFFFFFFFF);
  static const bgLight = Color(0xFFF7F7FA);
  static const inkLight = Color(0xFF171717);
  static const mutedLight = Color(0xFF5F616B);
  static const edgeLight = Color(0xFFDCDCE3);

  static bool _dark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

  /// Gold for small text and icons: the brand gold on dark, a deeper one on light so it stays readable.
  static Color goldInk(BuildContext context) => _dark(context) ? gold : const Color(0xFF7A5A06);

  /// Status colours. Always pair them with a label and an icon.
  static Color good(BuildContext context) => _dark(context) ? const Color(0xFF3FB56A) : const Color(0xFF1F7A3F);
  static Color warn(BuildContext context) => _dark(context) ? const Color(0xFFE0A030) : const Color(0xFF8A5A00);
  static Color bad(BuildContext context) => _dark(context) ? const Color(0xFFE5645A) : const Color(0xFFB3261E);
  static Color mutedOf(BuildContext context) => _dark(context) ? muted : mutedLight;
}

/// Spacing steps. Screen gutter is [l], the gap between cards is [m].
class Gap {
  static const xs = 4.0, s = 8.0, m = 12.0, l = 16.0, xl = 24.0;

  /// Content never grows wider than this, so tablets keep readable lines.
  static const maxContent = 560.0;
}

/// The type scale. Colours come from the theme, so these work in light and dark.
class FQText {
  static const display = TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.15);
  static const title = TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.2);
  static const heading = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
  static const body = TextStyle(fontSize: 15, height: 1.35);
  static const label = TextStyle(fontSize: 13, fontWeight: FontWeight.w600);
  static const caption = TextStyle(fontSize: 12);
}

ThemeData fitcheqTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final ink = dark ? FQ.ink : FQ.inkLight;
  final muted = dark ? FQ.muted : FQ.mutedLight;
  final edge = dark ? FQ.edge : FQ.edgeLight;
  final panel = dark ? FQ.surfaceDark : FQ.surfaceLight;
  final goldInk = dark ? FQ.gold : const Color(0xFF7A5A06);
  final scheme = ColorScheme.fromSeed(seedColor: FQ.gold, brightness: b).copyWith(
    primary: FQ.gold,
    onPrimary: FQ.onGold,
    surface: panel,
    onSurface: ink,
    onSurfaceVariant: muted,
    outline: edge,
    outlineVariant: edge,
    error: dark ? const Color(0xFFE5645A) : const Color(0xFFB3261E),
  );
  final field = OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: edge));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    fontFamily: 'Inter',
    hintColor: muted,
    dividerColor: edge,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: ink,
      titleTextStyle: FQText.heading.copyWith(color: ink, fontFamily: 'Inter'),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? FQ.graphite : panel.withValues(alpha: 0.55),
      border: field,
      enabledBorder: field,
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: goldInk, width: 2)),
      floatingLabelStyle: TextStyle(color: goldInk),
      errorMaxLines: 3,
      helperMaxLines: 3,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: goldInk,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, fontFamily: 'Inter'),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: FQ.gold,
        foregroundColor: FQ.onGold,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, fontFamily: 'Inter'),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(color: edge),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, fontFamily: 'Inter'),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.transparent,
      selectedColor: FQ.gold.withValues(alpha: dark ? 0.22 : 0.35),
      checkmarkColor: ink,
      labelStyle: TextStyle(color: ink, fontWeight: FontWeight.w600, fontFamily: 'Inter'),
      side: BorderSide(color: edge),
      shape: const StadiumBorder(),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: panel,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: edge)),
      titleTextStyle: FQText.heading.copyWith(color: ink, fontSize: 18, fontFamily: 'Inter'),
      contentTextStyle: FQText.body.copyWith(color: ink, fontFamily: 'Inter'),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: FQ.gold, linearTrackColor: ink.withValues(alpha: 0.10)),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFF2B2B30) : FQ.inkLight,
      contentTextStyle: const TextStyle(color: FQ.ink, fontFamily: 'Inter', fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    dividerTheme: DividerThemeData(color: edge.withValues(alpha: dark ? 0.9 : 1), thickness: 1),
  );
}

/// Soft gold and blue glow behind the glass, the colour the blur picks up.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Dark is the flat Figma canvas; light keeps a soft glow.
    if (dark) return ColoredBox(color: FQ.graphite, child: child);
    return ColoredBox(
      color: FQ.bgLight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-0.9, -1.0),
            radius: 1.3,
            colors: [FQ.gold.withValues(alpha: 0.30), Colors.transparent],
          ),
        ),
        child: child,
      ),
    );
  }
}

/// The Figma card: panel fill, 1px edge border, 16px radius, a soft drop
/// shadow and a faint highlight along the top edge. Light mode stays frosted.
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 16, this.color, this.borderColor, this.blur = false});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Overrides the fill (for cards that sit on a photo).
  final Color? color;
  final Color? borderColor;

  /// Blur what is behind the card. Only for cards over a photo.
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final solid = MediaQuery.highContrastOf(context);
    final shape = BorderRadius.circular(radius);
    final fill = color ?? (dark ? FQ.surfaceDark : FQ.surfaceLight.withValues(alpha: solid ? 1 : 0.72));
    final box = Container(
      decoration: BoxDecoration(
        borderRadius: shape,
        color: fill,
        border: Border.all(color: borderColor ?? (dark ? FQ.edge : const Color(0xB3FFFFFF))),
        boxShadow: dark
            ? const [BoxShadow(color: Color(0x66000000), blurRadius: 4, offset: Offset(0, 2)), BoxShadow(color: Color(0xCC000000), blurRadius: 28, spreadRadius: -10, offset: Offset(0, 12))]
            : [BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 30, offset: const Offset(0, 10))],
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          // inset 0 1px 0 #ffffff0b: a hairline highlight along the top edge.
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, 0.02, 0.02],
            colors: [Colors.white.withValues(alpha: dark ? 0.045 : 0.4), Colors.transparent, Colors.transparent],
          ),
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
    if (!blur || solid) return box;
    return ClipRRect(borderRadius: shape, child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12), child: box));
  }
}

/// Full-bleed gym photo with the Figma dark overlay. Decorative.
class PhotoBackdrop extends StatelessWidget {
  const PhotoBackdrop({super.key, this.asset = 'assets/images/login_backdrop.webp', this.alignment = Alignment.centerLeft});
  final String asset;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Stack(fit: StackFit.expand, children: [
          const ColoredBox(color: Color(0xFF211B14)),
          Image.asset(asset, fit: BoxFit.cover, alignment: alignment, gaplessPlayback: true, errorBuilder: (_, _, _) => const SizedBox.shrink()),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, 0.45, 1], colors: FQ.photoOverlay),
            ),
          ),
        ]),
      );
}

/// A rounded photo strip with a dark gradient and content on top (the Home hero).
class PhotoHero extends StatelessWidget {
  const PhotoHero({super.key, required this.child, this.asset = 'assets/images/gym_hero.webp', this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final String asset;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(16);
    return Container(
      decoration: BoxDecoration(
        borderRadius: shape,
        border: Border.all(color: FQ.edge),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 4, offset: Offset(0, 2)), BoxShadow(color: Color(0xCC000000), blurRadius: 28, spreadRadius: -10, offset: Offset(0, 12))],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: Stack(children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: Image.asset(asset, fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: FQ.surfaceDark)),
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x66090909), Color(0xB3090909), Color(0xE6090909)]),
              ),
            ),
          ),
          Padding(padding: padding, child: DefaultTextStyle.merge(style: const TextStyle(color: FQ.ink), child: child)),
        ]),
      ),
    );
  }
}

/// Gold glass button: gloss highlight on top, dark text for contrast.
class GoldButton extends StatelessWidget {
  const GoldButton({super.key, required this.label, required this.onPressed, this.busy = false});
  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    return AnimatedOpacity(
      opacity: enabled ? 1 : 0.55,
      duration: motionDuration(context, const Duration(milliseconds: 180)),
      child: Pressable(
        enabled: enabled,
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
              onTap: enabled ? onPressed : null,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Center(
                  child: busy
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: FQ.onGold))
                      : Text(label, style: const TextStyle(color: FQ.onGold, fontWeight: FontWeight.w700, fontSize: 16)),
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
        color: dark ? FQ.surfaceDark : FQ.surfaceLight.withValues(alpha: solid ? 1 : 0.72),
        border: Border(top: BorderSide(color: dark ? FQ.edge : const Color(0xB3FFFFFF))),
      ),
      child: child,
    );
    return solid || dark ? bar : ClipRect(child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18), child: bar));
  }
}
