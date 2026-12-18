import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainer_mobile/api.dart';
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
}
