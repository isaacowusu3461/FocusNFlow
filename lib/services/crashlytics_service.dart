import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

enum CrashCategory {
  authentication,
  firestore,
  storage,
  messaging,
  scheduling,
  optimization,
  remoteConfig,
  diagnostics,
  unknown,
}

typedef CrashErrorRecorder = Future<void> Function(
  Object error,
  StackTrace stackTrace,
  String reason,
  bool fatal,
);

typedef CrashLogWriter = Future<void> Function(String message);

typedef CrashKeyWriter = Future<void> Function(String key, Object value);

typedef CrashTrigger = void Function();

class CrashlyticsService {
  final CrashErrorRecorder _recorder;
  final CrashLogWriter _logWriter;
  final CrashKeyWriter _keyWriter;
  final CrashTrigger _crashTrigger;
  final bool _testCrashEnabled;

  // Test crashes are disabled unless explicitly enabled
  // when building or running the application.
  static const bool testCrashEnabled = bool.fromEnvironment(
    'ENABLE_CRASHLYTICS_TEST',
    defaultValue: false,
  );

  static const allowedOperations = <String>{
    'initialize',
    'sign_in',
    'register',
    'load_data',
    'save_data',
    'upload_resource',
    'download_resource',
    'register_notifications',
    'generate_plan',
    'optimize_plan',
    'refresh_config',
    'manual_test',
    'unknown',
  };

  // Keep the named parameters for dependency injection
  // and redirect initialization to the private constructor.
  CrashlyticsService({
    required CrashErrorRecorder recorder,
    required CrashLogWriter logWriter,
    required CrashKeyWriter keyWriter,
    required CrashTrigger crashTrigger,
    bool enableTestCrash = false,
  }) : this._(recorder, logWriter, keyWriter, crashTrigger, enableTestCrash);

  CrashlyticsService._(
    this._recorder,
    this._logWriter,
    this._keyWriter,
    this._crashTrigger,
    this._testCrashEnabled,
  );

  factory CrashlyticsService.firebase() {
    return CrashlyticsService(
      recorder: (error, stackTrace, reason, fatal) async {
        await FirebaseCrashlytics.instance.recordError(
          error,
          stackTrace,
          reason: reason,
          fatal: fatal,
        );
      },
      logWriter: (message) async {
        await FirebaseCrashlytics.instance.log(message);
      },
      keyWriter: (key, value) async {
        await FirebaseCrashlytics.instance.setCustomKey(key, value);
      },
      crashTrigger: () {
        FirebaseCrashlytics.instance.crash();
      },
      enableTestCrash: testCrashEnabled,
    );
  }

  bool get canTriggerTestCrash => _testCrashEnabled;

  static String sanitizeOperation(String operation) {
    if (allowedOperations.contains(operation)) {
      return operation;
    }

    return 'unknown';
  }

  static String classifyError(Object error) {
    if (error is StateError) {
      return 'StateError';
    }

    if (error is ArgumentError) {
      return 'ArgumentError';
    }

    if (error is FormatException) {
      return 'FormatException';
    }

    if (error is UnsupportedError) {
      return 'UnsupportedError';
    }

    if (error is Exception) {
      return 'Exception';
    }

    if (error is Error) {
      return 'Error';
    }

    return 'UnknownError';
  }

  Future<void> recordNonFatal(
    Object error,
    StackTrace stackTrace, {
    required CrashCategory category,
    required String operation,
  }) async {
    final safeOperation = sanitizeOperation(operation);
    final errorType = classifyError(error);

    try {
      // Avoid sending raw exception messages because they
      // may contain private academic or account information.
      await _recorder(
        Exception('FocusNFlow $errorType'),
        stackTrace,
        '${category.name}:$safeOperation',
        false,
      );
    } catch (_) {
      debugPrint('Crashlytics reporting unavailable.');
    }
  }

  Future<void> logOperation({
    required CrashCategory category,
    required String operation,
  }) async {
    final safeOperation = sanitizeOperation(operation);

    try {
      await _logWriter('${category.name}:$safeOperation');
    } catch (_) {
      debugPrint('Crashlytics logging unavailable.');
    }
  }

  Future<void> setDiagnosticContext({
    required CrashCategory category,
    required String operation,
  }) async {
    final safeOperation = sanitizeOperation(operation);

    try {
      await _keyWriter('feature_category', category.name);

      await _keyWriter('feature_operation', safeOperation);
    } catch (_) {
      debugPrint('Crashlytics diagnostic context unavailable.');
    }
  }

  Future<void> reportTestNonFatal() async {
    if (!_testCrashEnabled) {
      return;
    }

    try {
      throw StateError('FocusNFlow controlled non-fatal test');
    } catch (error, stackTrace) {
      await recordNonFatal(
        error,
        stackTrace,
        category: CrashCategory.diagnostics,
        operation: 'manual_test',
      );
    }
  }

  Future<bool> triggerTestCrash() async {
    if (!_testCrashEnabled) {
      return false;
    }

    await setDiagnosticContext(
      category: CrashCategory.diagnostics,
      operation: 'manual_test',
    );

    await logOperation(
      category: CrashCategory.diagnostics,
      operation: 'manual_test',
    );

    _crashTrigger();

    return true;
  }
}
