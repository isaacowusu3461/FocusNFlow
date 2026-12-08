import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:focusnflow/providers/auth_provider.dart';
import 'package:focusnflow/screens/auth/login_screen.dart';
import 'package:focusnflow/services/auth_service.dart';

class MockAuthService extends Mock implements AuthService {}

void main() {
  late MockAuthService mockAuthService;

  setUp(() {
    mockAuthService = MockAuthService();
  });

  Future<void> openLoginScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authServiceProvider.overrideWithValue(mockAuthService)],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
  }

  Future<void> tapGoogleButton(WidgetTester tester) async {
    final button = find.byKey(const Key('google_sign_in_button'));

    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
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

    final button = find.byTooltip('Show password');

    await tester.ensureVisible(button);
    await tester.tap(button);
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

  testWidgets('Google Sign-In button is displayed', (tester) async {
    await openLoginScreen(tester);

    expect(find.byKey(const Key('google_sign_in_button')), findsOneWidget);

    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('Google Sign-In does not require email form validation', (
    tester,
  ) async {
    when(() => mockAuthService.signInWithGoogle())
        .thenAnswer((_) async => true);

    await openLoginScreen(tester);
    await tapGoogleButton(tester);
    await tester.pumpAndSettle();

    verify(() => mockAuthService.signInWithGoogle()).called(1);

    expect(find.text('Please enter your email'), findsNothing);

    expect(find.text('Please enter your password'), findsNothing);
  });

  testWidgets('Google Sign-In cancellation restores the button', (
    tester,
  ) async {
    when(() => mockAuthService.signInWithGoogle())
        .thenAnswer((_) async => false);

    await openLoginScreen(tester);
    await tapGoogleButton(tester);
    await tester.pumpAndSettle();

    expect(find.text('Google Sign-In was canceled.'), findsOneWidget);

    final button = tester.widget<OutlinedButton>(
      find.byKey(const Key('google_sign_in_button')),
    );

    expect(button.onPressed, isNotNull);
  });

  testWidgets('Google Sign-In prevents duplicate requests and handles errors', (
    tester,
  ) async {
    final completer = Completer<bool>();

    when(() => mockAuthService.signInWithGoogle())
        .thenAnswer((_) => completer.future);

    await openLoginScreen(tester);
    await tapGoogleButton(tester);

    final googleButton = tester.widget<OutlinedButton>(
      find.byKey(const Key('google_sign_in_button')),
    );

    final emailButton = tester.widget<FilledButton>(find.byType(FilledButton));

    expect(googleButton.onPressed, isNull);
    expect(emailButton.onPressed, isNull);

    expect(find.text('Signing in...'), findsOneWidget);

    completer.completeError(
      FirebaseAuthException(code: 'network-request-failed'),
    );

    await tester.pumpAndSettle();

    expect(
      find.text('Network unavailable. Check your connection.'),
      findsOneWidget,
    );

    final restoredButton = tester.widget<OutlinedButton>(
      find.byKey(const Key('google_sign_in_button')),
    );

    expect(restoredButton.onPressed, isNotNull);

    verify(() => mockAuthService.signInWithGoogle()).called(1);
  });
}
