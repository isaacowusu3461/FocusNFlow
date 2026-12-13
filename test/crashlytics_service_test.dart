import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/services/crashlytics_service.dart';

void main() {
  late CrashlyticsService service;
  late List<Map<String, Object>> reports;
  late List<String> logs;
  late Map<String, Object> keys;
  late int crashCount;

  CrashlyticsService createService({
    bool enabled = false,
    bool failReporting = false,
  }) {
    return CrashlyticsService(
      recorder: (error, stackTrace, reason, fatal) async {
        if (failReporting) {
          throw StateError('Reporting unavailable');
        }

        reports.add({
          'error': error.toString(),
          'stack': stackTrace,
          'reason': reason,
          'fatal': fatal,
        });
      },
      logWriter: (message) async {
        if (failReporting) {
          throw StateError('Logging unavailable');
        }

        logs.add(message);
      },
      keyWriter: (key, value) async {
        if (failReporting) {
          throw StateError('Custom keys unavailable');
        }

        keys[key] = value;
      },
      crashTrigger: () {
        crashCount++;
      },
      enableTestCrash: enabled,
    );
  }

  setUp(() {
    reports = [];
    logs = [];
    keys = {};
    crashCount = 0;

    service = createService();
  });

  group('Crashlytics operation validation', () {
    test('T1: supported operation is retained', () {
      expect(
        CrashlyticsService.sanitizeOperation('generate_plan'),
        'generate_plan',
      );
    });

    test('T2: unknown operation is sanitized', () {
      expect(CrashlyticsService.sanitizeOperation('invalid'), 'unknown');
    });

    test('T3: empty operation is sanitized', () {
      expect(CrashlyticsService.sanitizeOperation(''), 'unknown');
    });

    test('T4: email cannot be used as an operation', () {
      expect(
        CrashlyticsService.sanitizeOperation('student@example.com'),
        'unknown',
      );
    });

    test('T5: private assignment title is sanitized', () {
      expect(
        CrashlyticsService.sanitizeOperation('Private assignment title'),
        'unknown',
      );
    });

    test('T6: supported operations remain valid', () {
      for (final operation in CrashlyticsService.allowedOperations) {
        expect(CrashlyticsService.sanitizeOperation(operation), operation);
      }
    });
  });

  group('Error classification', () {
    test('T7: StateError is classified', () {
      expect(
        CrashlyticsService.classifyError(StateError('Private data')),
        'StateError',
      );
    });

    test('T8: ArgumentError is classified', () {
      expect(
        CrashlyticsService.classifyError(ArgumentError('Invalid input')),
        'ArgumentError',
      );
    });

    test('T9: FormatException is classified', () {
      expect(
        CrashlyticsService.classifyError(
          const FormatException('Invalid format'),
        ),
        'FormatException',
      );
    });

    test('T10: UnsupportedError is classified', () {
      expect(
        CrashlyticsService.classifyError(
          UnsupportedError('Unsupported operation'),
        ),
        'UnsupportedError',
      );
    });

    test('T11: general Exception is classified', () {
      expect(
        CrashlyticsService.classifyError(Exception('Private message')),
        'Exception',
      );
    });

    test('T12: unknown error object is classified', () {
      expect(CrashlyticsService.classifyError('Private text'), 'UnknownError');
    });
  });

  group('Non-fatal reporting', () {
    test('T13: non-fatal report is recorded', () async {
      await service.recordNonFatal(
        StateError('Test'),
        StackTrace.current,
        category: CrashCategory.scheduling,
        operation: 'generate_plan',
      );

      expect(reports.length, 1);
    });

    test('T14: non-fatal flag is false', () async {
      await service.recordNonFatal(
        StateError('Test'),
        StackTrace.current,
        category: CrashCategory.storage,
        operation: 'upload_resource',
      );

      expect(reports.single['fatal'], false);
    });

    test('T15: category and operation are recorded', () async {
      await service.recordNonFatal(
        StateError('Test'),
        StackTrace.current,
        category: CrashCategory.optimization,
        operation: 'optimize_plan',
      );

      expect(reports.single['reason'], 'optimization:optimize_plan');
    });

    test('T16: original stack trace is preserved', () async {
      final stack = StackTrace.current;

      await service.recordNonFatal(
        Exception('Test'),
        stack,
        category: CrashCategory.firestore,
        operation: 'save_data',
      );

      expect(reports.single['stack'], same(stack));
    });

    test('T17: raw exception message is removed', () async {
      await service.recordNonFatal(
        StateError('student@example.com'),
        StackTrace.current,
        category: CrashCategory.authentication,
        operation: 'sign_in',
      );

      expect(
        reports.single['error'].toString(),
        isNot(contains('student@example.com')),
      );
    });

    test('T18: private resource filename is removed', () async {
      await service.recordNonFatal(
        Exception('private_assignment.pdf'),
        StackTrace.current,
        category: CrashCategory.storage,
        operation: 'upload_resource',
      );

      expect(
        reports.single['error'].toString(),
        isNot(contains('private_assignment.pdf')),
      );
    });

    test('T19: invalid operation is sanitized', () async {
      await service.recordNonFatal(
        Exception('Test'),
        StackTrace.current,
        category: CrashCategory.unknown,
        operation: 'Private operation',
      );

      expect(reports.single['reason'], 'unknown:unknown');
    });

    test('T20: reporting failure does not propagate', () async {
      final failingService = createService(failReporting: true);

      await expectLater(
        failingService.recordNonFatal(
          StateError('Test'),
          StackTrace.current,
          category: CrashCategory.firestore,
          operation: 'save_data',
        ),
        completes,
      );
    });
  });

  group('Diagnostic logs and keys', () {
    test('T21: operation log is recorded', () async {
      await service.logOperation(
        category: CrashCategory.scheduling,
        operation: 'generate_plan',
      );

      expect(logs, ['scheduling:generate_plan']);
    });

    test('T22: private log content is sanitized', () async {
      await service.logOperation(
        category: CrashCategory.unknown,
        operation: 'student@example.com',
      );

      expect(logs, ['unknown:unknown']);
    });

    test('T23: diagnostic category is recorded', () async {
      await service.setDiagnosticContext(
        category: CrashCategory.storage,
        operation: 'upload_resource',
      );

      expect(keys['feature_category'], 'storage');
    });

    test('T24: diagnostic operation is recorded', () async {
      await service.setDiagnosticContext(
        category: CrashCategory.storage,
        operation: 'upload_resource',
      );

      expect(keys['feature_operation'], 'upload_resource');
    });

    test('T25: only predefined keys are recorded', () async {
      await service.setDiagnosticContext(
        category: CrashCategory.messaging,
        operation: 'register_notifications',
      );

      expect(keys.keys.toSet(), {'feature_category', 'feature_operation'});
    });

    test('T26: logging failure does not propagate', () async {
      final failingService = createService(failReporting: true);

      await expectLater(
        failingService.logOperation(
          category: CrashCategory.messaging,
          operation: 'register_notifications',
        ),
        completes,
      );
    });

    test('T27: custom key failure does not propagate', () async {
      final failingService = createService(failReporting: true);

      await expectLater(
        failingService.setDiagnosticContext(
          category: CrashCategory.diagnostics,
          operation: 'manual_test',
        ),
        completes,
      );
    });
  });

  group('Controlled crash protection', () {
    test('T28: test crashes are disabled by default', () {
      expect(service.canTriggerTestCrash, isFalse);
    });

    test('T29: disabled crash request returns false', () async {
      expect(await service.triggerTestCrash(), isFalse);
    });

    test('T30: disabled crash does not invoke trigger', () async {
      await service.triggerTestCrash();

      expect(crashCount, 0);
    });

    test('T31: disabled crash does not write keys', () async {
      await service.triggerTestCrash();

      expect(keys, isEmpty);
    });

    test('T32: disabled non-fatal test is ignored', () async {
      await service.reportTestNonFatal();

      expect(reports, isEmpty);
    });

    test('T33: explicitly enabled test crash is allowed', () {
      final enabledService = createService(enabled: true);

      expect(enabledService.canTriggerTestCrash, isTrue);
    });

    test('T34: enabled crash invokes injected trigger', () async {
      final enabledService = createService(enabled: true);

      expect(await enabledService.triggerTestCrash(), isTrue);

      expect(crashCount, 1);
    });

    test('T35: test crash records diagnostic context', () async {
      final enabledService = createService(enabled: true);

      await enabledService.triggerTestCrash();

      expect(keys['feature_category'], 'diagnostics');
      expect(keys['feature_operation'], 'manual_test');
    });

    test('T36: test crash records diagnostic log', () async {
      final enabledService = createService(enabled: true);

      await enabledService.triggerTestCrash();

      expect(logs, ['diagnostics:manual_test']);
    });

    test('T37: enabled non-fatal test records an error', () async {
      final enabledService = createService(enabled: true);

      await enabledService.reportTestNonFatal();

      expect(reports.length, 1);
      expect(reports.single['fatal'], false);
    });

    test('T38: non-fatal test uses diagnostics category', () async {
      final enabledService = createService(enabled: true);

      await enabledService.reportTestNonFatal();

      expect(reports.single['reason'], 'diagnostics:manual_test');
    });

    test('T39: non-fatal test does not crash the app', () async {
      final enabledService = createService(enabled: true);

      await enabledService.reportTestNonFatal();

      expect(crashCount, 0);
    });

    test('T40: test crash is not blocked by logging failure', () async {
      final enabledService = createService(enabled: true, failReporting: true);

      await enabledService.triggerTestCrash();

      expect(crashCount, 1);
    });
  });
}
