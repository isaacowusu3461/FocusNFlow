import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/screens/auth/login_screen.dart';

void main() {
  Future<void> openLoginScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LoginScreen())),
    );
  }

  testWidgets('Login screen displays required fields', (tester) async {
    await openLoginScreen(tester);

    expect(find.text('FocusNFlow'), findsOneWidget);
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
  });

  testWidgets('Empty login form displays validation errors', (tester) async {
    await openLoginScreen(tester);

    final button = find.widgetWithText(FilledButton, 'Sign In');

    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.text('Please enter your email'), findsOneWidget);

    expect(find.text('Please enter your password'), findsOneWidget);
  });

  testWidgets('Invalid email is rejected', (tester) async {
    await openLoginScreen(tester);

    await tester.enterText(find.byType(TextFormField).first, 'invalid-email');

    await tester.enterText(find.byType(TextFormField).last, 'TestPassword123');

    final button = find.widgetWithText(FilledButton, 'Sign In');

    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.text('Please enter a valid email address'), findsOneWidget);
  });

  testWidgets('Password visibility can be changed', (tester) async {
    await openLoginScreen(tester);

    expect(
      tester.widget<EditableText>(find.byType(EditableText).last).obscureText,
      isTrue,
    );

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();

    expect(
      tester.widget<EditableText>(find.byType(EditableText).last).obscureText,
      isFalse,
    );
  });

  testWidgets('Registration screen opens from login', (tester) async {
    await openLoginScreen(tester);

    final button = find.text('Create Account');

    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.text('Join FocusNFlow'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
  });

  testWidgets('Password reset screen opens from login', (tester) async {
    await openLoginScreen(tester);

    final button = find.text('Forgot Password?');

    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.text('Forgot Your Password?'), findsOneWidget);
    expect(find.text('Send Reset Link'), findsOneWidget);
  });
}
