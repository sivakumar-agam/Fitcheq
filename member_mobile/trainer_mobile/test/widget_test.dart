import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainer_mobile/api.dart';
import 'package:trainer_mobile/consent.dart';
import 'package:trainer_mobile/format.dart';
import 'package:trainer_mobile/main.dart';

void main() {
  testWidgets('shows OTP sign-in with no password field, in light and dark', (tester) async {
    api.ready = true; // skip the stored-session check
    await tester.pumpWidget(const FitcheqApp());
    await tester.pump();
    expect(find.text('Sign in with your mobile number'), findsOneWidget);
    expect(find.text('Send code'), findsOneWidget);
    expect(find.text('Password'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pump();
    expect(find.text('Send code'), findsOneWidget);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  });

  testWidgets('consent screen shows the notice, I agree and Sign out', (tester) async {
    var signedOut = false;
    await tester.pumpWidget(MaterialApp(
      home: ConsentView(title: 'Privacy notice', text: 'We store your plan.', version: 1, onAccepted: () {}, onSignOut: () => signedOut = true),
    ));
    expect(find.text('Privacy notice'), findsOneWidget);
    expect(find.text('We store your plan.'), findsOneWidget);
    expect(find.text('I agree'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    expect(signedOut, isTrue);
  });

  group('hours formatting', () {
    test('time12', () {
      expect(time12('00:00'), '12:00 am');
      expect(time12('06:05'), '6:05 am');
      expect(time12('12:00'), '12:00 pm');
      expect(time12('17:30'), '5:30 pm');
      expect(time12('soon'), 'soon');
    });
    test('timesIn12h rewrites labels', () {
      expect(timesIn12h('Open until 21:00'), 'Open until 9:00 pm');
      expect(timesIn12h('Closed now, opens at 06:00'), 'Closed now, opens at 6:00 am');
    });
    test('dayHours', () {
      expect(dayHours({'closed': true, 'sessions': []}), 'Closed');
      expect(dayHours(null), 'Closed');
      expect(
        dayHours({'closed': false, 'sessions': [{'open': '06:00', 'close': '10:00'}, {'open': '16:00', 'close': '21:00'}]}),
        '6:00 am – 10:00 am, 4:00 pm – 9:00 pm',
      );
    });
  });

  test('profile validation', () {
    expect(validateHeight('49'), isNotNull);
    expect(validateHeight('170'), isNull);
    expect(validateTarget(''), isNull);
    expect(validateTarget('19'), isNotNull);
    expect(validateTarget('70'), isNull);
    expect(validateGoal('a' * 201), isNotNull);
  });
}
