import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trainer_mobile/art.dart';
import 'package:trainer_mobile/auth.dart';
import 'package:trainer_mobile/glass.dart';
import 'package:trainer_mobile/motion.dart';
import 'package:trainer_mobile/widgets.dart';

Widget _host(Widget child, {bool still = false}) => MaterialApp(
      theme: fitcheqTheme(Brightness.dark),
      home: MediaQuery(data: MediaQueryData(disableAnimations: still), child: Scaffold(body: Center(child: child))),
    );

double _opacity(WidgetTester tester) => tester.widget<FadeTransition>(find.descendant(of: find.byType(FadeSlideIn), matching: find.byType(FadeTransition))).opacity.value;

void main() {
  testWidgets('FadeSlideIn shows its final state at once when animations are disabled', (tester) async {
    await tester.pumpWidget(_host(const FadeSlideIn(index: 4, child: Text('card')), still: true));
    expect(_opacity(tester), 1);
    expect(tester.getTopLeft(find.text('card')).dy, tester.getTopLeft(find.byType(FadeSlideIn)).dy);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('FadeSlideIn fades and slides in, then settles', (tester) async {
    await tester.pumpWidget(_host(const FadeSlideIn(index: 1, child: Text('card'))));
    expect(_opacity(tester), 0);
    expect(tester.getTopLeft(find.text('card')).dy - tester.getTopLeft(find.byType(FadeSlideIn)).dy, 12);
    await tester.pumpAndSettle();
    expect(_opacity(tester), 1);
    expect(tester.getTopLeft(find.text('card')).dy, tester.getTopLeft(find.byType(FadeSlideIn)).dy);
  });

  testWidgets('AnimatedCount shows the final value at once when animations are disabled', (tester) async {
    await tester.pumpWidget(_host(const AnimatedCount(72.5, fractionDigits: 1, suffix: ' kg'), still: true));
    expect(find.text('72.5 kg'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('AnimatedCount counts up from zero to its exact final text', (tester) async {
    await tester.pumpWidget(_host(const AnimatedCount(40, finalText: '40 done')));
    expect(find.text('0'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('40 done'), findsOneWidget);
  });

  testWidgets('bars, rings, skeletons and art are still when animations are disabled', (tester) async {
    await tester.pumpWidget(_host(
      const Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(width: 200, child: AnimatedBar(value: 0.5)),
        AnimatedRing(value: 0.5),
        Shimmer(width: 100),
        HeroArt(size: 120, pulse: true),
        DumbbellArt(),
        KettlebellArt(),
        PulseArt(),
        BowlArt(),
      ]),
      still: true,
    ));
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TickTile keeps 48px targets, ticks on a row tap and skips on Skip', (tester) async {
    var toggles = 0, skips = 0;
    Widget build(TickStatus status) => _host(SizedBox(
          width: 288,
          child: TickTile(overline: 'Lunch', title: 'Dal and rice', status: status, doneLabel: 'Had it', onToggle: () => toggles++, onSkip: () => skips++),
        ));
    await tester.pumpWidget(build(TickStatus.todo));
    expect(tester.getSize(find.byType(InkWell).first).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(find.widgetWithText(TextButton, 'Skip')).height, greaterThanOrEqualTo(48));
    expect(find.text('Had it'), findsNothing);
    await tester.tap(find.text('Dal and rice'));
    expect(toggles, 1);
    await tester.tap(find.text('Skip'));
    expect(skips, 1);
    await tester.pumpWidget(build(TickStatus.done));
    await tester.pumpAndSettle();
    expect(find.text('Had it'), findsOneWidget); // the colour always comes with a word
    expect(find.byIcon(Icons.check_rounded), findsWidgets);
    await tester.pumpWidget(build(TickStatus.skipped));
    await tester.pumpAndSettle();
    expect(find.text('Skipped'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
  });

  testWidgets('CelebrationBurst plays once when triggered and not at all under reduced motion', (tester) async {
    await tester.pumpWidget(_host(const CelebrationBurst(trigger: 0, child: SizedBox(width: 100, height: 100))));
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(_host(const CelebrationBurst(trigger: 1, child: SizedBox(width: 100, height: 100))));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(_host(const CelebrationBurst(trigger: 2, child: SizedBox(width: 100, height: 100)), still: true));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('Pressable leaves the tap to the button it wraps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_host(SizedBox(width: 200, child: GoldButton(label: 'Go', onPressed: () => taps++))));
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('sign-in moves from the phone step to the code step and back', (tester) async {
    final sent = <String>[];
    final client = MockClient((req) async {
      sent.add('${req.method} ${req.url.path}');
      return http.Response('{}', 200);
    });
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(theme: fitcheqTheme(Brightness.dark), home: const SignInScreen()));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '9876543210');
      await tester.tap(find.text('Send code'));
      await tester.pumpAndSettle();
      expect(sent, ['POST /v1/auth/otp/request']);
      expect(find.text('Enter the code we texted to 9876543210'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      await tester.ensureVisible(find.text('Use a different number'));
      await tester.tap(find.text('Use a different number'));
      await tester.pumpAndSettle();
      expect(find.text('Send code'), findsOneWidget);
      expect(tester.takeException(), isNull);
      // Unmount so the resend countdown timer is cancelled.
      await tester.pumpWidget(const SizedBox());
    }, () => client);
  });
}
