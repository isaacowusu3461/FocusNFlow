import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/services/profile_service.dart';

void main() {
  group('Course normalization', () {
    test('Converts course codes to uppercase', () {
      expect(ProfileService.normalizeCourses(['csc 6360']), ['CSC 6360']);
    });

    test('Removes surrounding whitespace', () {
      expect(ProfileService.normalizeCourses([' CSC 6360 ']), ['CSC 6360']);
    });

    test('Removes duplicate courses', () {
      expect(
        ProfileService.normalizeCourses(['CSC 6360', 'csc 6360', 'CSC 6360']),
        ['CSC 6360'],
      );
    });

    test('Removes empty course entries', () {
      expect(ProfileService.normalizeCourses(['', ' ', 'CSC 6360']), [
        'CSC 6360',
      ]);
    });

    test('Sorts courses alphabetically', () {
      expect(
        ProfileService.normalizeCourses(['CSC 8210', 'CSC 6360', 'CSC 6370']),
        ['CSC 6360', 'CSC 6370', 'CSC 8210'],
      );
    });
  });

  group('Course validation', () {
    test('Accepts valid course code', () {
      expect(ProfileService.isValidCourse('CSC 6360'), isTrue);
    });

    test('Rejects invalid course code', () {
      expect(ProfileService.isValidCourse('Computer Science'), isFalse);
    });

    test('Rejects empty course code', () {
      expect(ProfileService.isValidCourse(''), isFalse);
    });
  });

  group('Study availability validation', () {
    test('Accepts a valid study time range', () {
      expect(ProfileService.isValidAvailability(540, 1020), isTrue);
    });

    test('Rejects end time before start time', () {
      expect(ProfileService.isValidAvailability(1020, 540), isFalse);
    });

    test('Rejects identical start and end times', () {
      expect(ProfileService.isValidAvailability(540, 540), isFalse);
    });

    test('Rejects time outside the valid daily range', () {
      expect(ProfileService.isValidAvailability(-1, 1020), isFalse);

      expect(ProfileService.isValidAvailability(540, 1440), isFalse);
    });
  });
}
