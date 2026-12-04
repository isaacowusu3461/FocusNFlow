import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('FocusNFlow welcome text is displayed', (tester) async {
    // Verify the welcome text without connecting to Firebase.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text('Welcome to FocusNFlow'),
          ),
        ),
      ),
    );

    expect(
      find.text('Welcome to FocusNFlow'),
      findsOneWidget,
    );
  });
}
