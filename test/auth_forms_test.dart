// Regression tests for the sign-up / sign-in forms: the Create Account
// button used to stay disabled after the form was filled in, because typing
// never rebuilt the screen.

import 'package:ask_iman/features/auth/auth_form_widgets.dart';
import 'package:ask_iman/features/auth/sign_in_screen.dart';
import 'package:ask_iman/features/auth/sign_up_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ElevatedButton _button(WidgetTester t) => t.widget<ElevatedButton>(
  find.descendant(
    of: find.byType(AuthPrimaryButton),
    matching: find.byType(ElevatedButton),
  ),
);

Future<void> _pump(WidgetTester t, Widget w, {Size size = const Size(390, 844)}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: w));
}

void main() {
  testWidgets('Create Account enables as soon as the form is valid', (t) async {
    await _pump(t, const SignUpScreen());
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(4));
    expect(_button(t).onPressed, isNull);

    await t.enterText(fields.at(0), 'Ahmed Ali');
    await t.enterText(fields.at(1), 'ahmed@example.com');
    await t.enterText(fields.at(2), 'secret12');
    await t.pump();
    expect(_button(t).onPressed, isNull, reason: 'confirm still empty');

    await t.enterText(fields.at(3), 'secret12');
    await t.pump();
    expect(_button(t).onPressed, isNotNull);

    // Editing the confirmation to a mismatch disables it again.
    await t.enterText(fields.at(3), 'secret13');
    await t.pump();
    expect(_button(t).onPressed, isNull);
  });

  testWidgets('Invalid email keeps the button disabled', (t) async {
    await _pump(t, const SignUpScreen());
    final fields = find.byType(TextField);
    await t.enterText(fields.at(0), 'Ahmed');
    await t.enterText(fields.at(1), 'not-an-email');
    await t.enterText(fields.at(2), 'secret12');
    await t.enterText(fields.at(3), 'secret12');
    await t.pump();
    expect(_button(t).onPressed, isNull);
  });

  testWidgets('Passwords are hidden by default and the toggle works', (t) async {
    await _pump(t, const SignUpScreen());
    EditableText pass() => t.widget<EditableText>(
      find.descendant(
        of: find.byType(TextField).at(2),
        matching: find.byType(EditableText),
      ),
    );
    expect(pass().obscureText, isTrue);
    await t.tap(find.byTooltip('Show password').first);
    await t.pump();
    expect(pass().obscureText, isFalse);
  });

  testWidgets('Sign in shows inline errors on an empty submit', (t) async {
    await _pump(t, const SignInScreen());
    await t.tap(find.text('Sign In'));
    await t.pump();
    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('Auth form fits narrow and desktop widths', (t) async {
    for (final size in const [Size(320, 640), Size(1440, 900)]) {
      await _pump(t, const SignUpScreen(), size: size);
      await t.pump();
      expect(t.takeException(), isNull, reason: '$size');
      final card = t.getSize(find.byType(AuthPrimaryButton));
      expect(card.width, lessThanOrEqualTo(kAuthCardMaxWidth), reason: '$size');
    }
  });

  test('validators', () {
    expect(validateEmail(' a@b.co '), isNull);
    expect(validateEmail('a@b'), isNotNull);
    expect(validateNewPassword('12345'), isNotNull);
    expect(validateNewPassword('123456'), isNull);
  });
}
