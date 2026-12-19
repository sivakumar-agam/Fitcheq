import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trainer_mobile/art.dart';
import 'package:trainer_mobile/glass.dart';
import 'package:trainer_mobile/motion.dart';
import 'package:trainer_mobile/widgets.dart';

Widget _host(Widget child, {bool reduce = false}) => MaterialApp(
      theme: fitcheqTheme(Brightness.dark),
      builder: (context, c) => MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: reduce), child: c!),
      home: Scaffold(body: Center(child: child)),
    );

double _opacity(WidgetTester tester) => tester.widget<FadeTransition>(find.descendant(of: find.byType(FadeSlideIn), matching: find.byType(FadeTransition))).opacity.value;

void main() {
  testWidgets('FadeSlideIn shows its final state at once under reduced motion', (tester) async {
    await tester.pumpWidget(_host(const FadeSlideIn(index: 5, child: Text('hello')), reduce: true));
    expect(find.text('hello'), findsOneWidget);
    expect(_opacity(tester), 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('FadeSlideIn animates in, waits for its index, and settles', (tester) async {
    await tester.pumpWidget(_host(const FadeSlideIn(index: 2, child: Text('hello'))));
    expect(_opacity(tester), 0);
    await tester.pump(const Duration(milliseconds: 100)); // still inside the 110ms delay
    expect(_opacity(tester), 0);
    await tester.pumpAndSettle();
    expect(_opacity(tester), 1);
  });

  testWidgets('FadeSlideIn built after its group settled does not replay', (tester) async {
    var show = false;
    late StateSetter set;
    await tester.pumpWidget(_host(FadeSlideGroup(
      child: StatefulBuilder(builder: (context, s) {
        set = s;
        return show ? const FadeSlideIn(child: Text('late')) : const SizedBox();
      }),
    )));
    await tester.pumpAndSettle();
    set(() => show = true);
    await tester.pump();
    expect(_opacity(tester), 1);
  });

  testWidgets('AnimatedCount shows the value at once under reduced motion', (tester) async {
    await tester.pumpWidget(_host(const AnimatedCount(42), reduce: true));
    expect(find.text('42'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('AnimatedCount counts up to the exact value', (tester) async {
    await tester.pumpWidget(_host(const AnimatedCount(87.5)));
    expect(find.text('0.0'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('87.5'), findsOneWidget);
  });

  testWidgets('AnimatedBar, Pressable and the illustrations render and settle', (tester) async {
    await tester.pumpWidget(_host(const Pressable(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(width: 200, child: AnimatedBar(value: 0.6, color: FQ.gold)),
        DumbbellArt(),
        KettlebellArt(),
        StopwatchArt(),
        ClipboardArt(),
        PulseArt(),
        HeroArt(shape: ArtShape.kettlebell),
      ]),
    )));
    await tester.pumpAndSettle();
    final g = await tester.startGesture(tester.getCenter(find.byType(Pressable)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 0.97);
    await g.up();
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('skeleton shimmer is still under reduced motion', (tester) async {
    await tester.pumpWidget(_host(const SkeletonList(), reduce: true));
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(_host(const SkeletonList()));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpWidget(const SizedBox()); // disposes cleanly, nothing pending
  });

  testWidgets('GoldButton shows a brief saved state when successTick goes up', (tester) async {
    Widget b(int tick) => _host(GoldButton(label: 'Save meals', onPressed: () {}, successTick: tick));
    await tester.pumpWidget(b(0));
    expect(find.text('Save meals'), findsOneWidget);
    await tester.pumpWidget(b(1));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Saved'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
    expect(find.text('Save meals'), findsOneWidget);
  });

  testWidgets('FadeIndexedStack keeps hidden children alive and untappable', (tester) async {
    var taps = 0;
    Widget s(int i) => _host(FadeIndexedStack(index: i, children: [
          TextButton(onPressed: () => taps++, child: const Text('one')),
          const TextField(),
        ]));
    await tester.pumpWidget(s(1));
    await tester.enterText(find.byType(TextField), 'kept');
    await tester.pumpWidget(s(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('one'));
    expect(taps, 1);
    await tester.pumpWidget(s(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('one'), warnIfMissed: false);
    expect(taps, 1);
    expect(find.text('kept'), findsOneWidget);
  });
}
