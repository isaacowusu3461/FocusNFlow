import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/core/validators.dart';

void main() {
  group('Name validation', () {
    test('Rejects empty name', () {
      expect(Validators.name(''), isNotNull);
    });

    test('Rejects a single character', () {
      expect(Validators.name('A'), isNotNull);
    });

    test('Accepts a valid name', () {
      expect(Validators.name('Test Student'), isNull);
    });
  });

  group('Email validation', () {
    test('Rejects empty email', () {
      expect(Validators.email(''), isNotNull);
    });

    test('Rejects invalid email', () {
      expect(Validators.email('invalid-email'), isNotNull);
    });

    test('Accepts a valid email', () {
      expect(Validators.email('student@example.com'), isNull);
    });
  });

  group('Password validation', () {
    test('Rejects empty password', () {
      expect(Validators.password(''), isNotNull);
    });

    test('Rejects short password', () {
      expect(Validators.password('abc123'), isNotNull);
    });

    test('Accepts password with eight or more characters', () {
      expect(Validators.password('TestPassword123'), isNull);
    });

    test('Rejects mismatched passwords', () {
      expect(
        Validators.confirmPassword('Password123', 'Password456'),
        isNotNull,
      );
    });

    test('Accepts matching passwords', () {
      expect(Validators.confirmPassword('Password123', 'Password123'), isNull);
    });
  });
}
