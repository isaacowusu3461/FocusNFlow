import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/models/app_config.dart';
import 'package:focusnflow/widgets/remote_feature_gate.dart';

void main() {
  group('AppConfig defaults', () {
    test('T1: AI planner is enabled by default', () {
      expect(AppConfig.defaults.aiPlannerEnabled, isTrue);
    });

    test('T2: graduate optimizer is enabled by default', () {
      expect(AppConfig.defaults.graduateOptimizerEnabled, isTrue);
    });

    test('T3: resource sharing is enabled by default', () {
      expect(AppConfig.defaults.resourceSharingEnabled, isTrue);
    });

    test('T4: campus banner is disabled by default', () {
      expect(AppConfig.defaults.campusBannerEnabled, isFalse);
    });

    test('T5: default banner message is correct', () {
      expect(AppConfig.defaults.campusBannerMessage, 'Welcome to FocusNFlow');
    });

    test('T6: default candidate limit is 24', () {
      expect(AppConfig.defaults.maxOptimizationCandidates, 24);
    });

    test('T7: Firebase defaults contain six parameters', () {
      expect(AppConfig.firebaseDefaults.length, 6);
    });

    test('T8: empty configuration uses defaults', () {
      expect(AppConfig.fromMap({}), AppConfig.defaults);
    });
  });

  group('Boolean configuration parsing', () {
    test('T9: accepts true boolean', () {
      expect(AppConfig.parseBoolean(true, fallback: false), isTrue);
    });

    test('T10: accepts false boolean', () {
      expect(AppConfig.parseBoolean(false, fallback: true), isFalse);
    });

    test('T11: accepts true string', () {
      expect(AppConfig.parseBoolean(' TRUE ', fallback: false), isTrue);
    });

    test('T12: accepts false string', () {
      expect(AppConfig.parseBoolean(' FALSE ', fallback: true), isFalse);
    });

    test('T13: accepts numeric true string', () {
      expect(AppConfig.parseBoolean('1', fallback: false), isTrue);
    });

    test('T14: accepts numeric false string', () {
      expect(AppConfig.parseBoolean('0', fallback: true), isFalse);
    });

    test('T15: invalid value uses fallback', () {
      expect(AppConfig.parseBoolean('invalid', fallback: true), isTrue);
    });

    test('T16: null value uses fallback', () {
      expect(AppConfig.parseBoolean(null, fallback: false), isFalse);
    });
  });

  group('Optimization candidate limit', () {
    test('T17: accepts valid integer', () {
      expect(AppConfig.sanitizeCandidateLimit(12), 12);
    });

    test('T18: accepts valid numeric string', () {
      expect(AppConfig.sanitizeCandidateLimit('8'), 8);
    });

    test('T19: preserves minimum candidate count', () {
      expect(AppConfig.sanitizeCandidateLimit(1), 2);
    });

    test('T20: preserves maximum candidate count', () {
      expect(AppConfig.sanitizeCandidateLimit(100), 24);
    });

    test('T21: negative limit is clamped', () {
      expect(AppConfig.sanitizeCandidateLimit(-10), 2);
    });

    test('T22: invalid string uses default limit', () {
      expect(AppConfig.sanitizeCandidateLimit('invalid'), 24);
    });

    test('T23: null limit uses default limit', () {
      expect(AppConfig.sanitizeCandidateLimit(null), 24);
    });

    test('T24: finite decimal is converted safely', () {
      expect(AppConfig.sanitizeCandidateLimit(12.9), 12);
    });

    test('T25: infinite value uses default limit', () {
      expect(AppConfig.sanitizeCandidateLimit(double.infinity), 24);
    });
  });

  group('Campus announcement validation', () {
    test('T26: trims announcement text', () {
      expect(AppConfig.sanitizeBanner('  Library open  '), 'Library open');
    });

    test('T27: empty message uses default', () {
      expect(AppConfig.sanitizeBanner('   '), AppConfig.defaultBannerMessage);
    });

    test('T28: null message uses default', () {
      expect(AppConfig.sanitizeBanner(null), AppConfig.defaultBannerMessage);
    });

    test('T29: long announcement is truncated', () {
      final message = List.filled(250, 'a').join();

      expect(AppConfig.sanitizeBanner(message).length, 200);
    });

    test('T30: enabled announcement is visible', () {
      const config = AppConfig(campusBannerEnabled: true);

      expect(config.shouldShowCampusBanner, isTrue);
    });

    test('T31: disabled announcement is hidden', () {
      expect(AppConfig.defaults.shouldShowCampusBanner, isFalse);
    });
  });

  group('Configuration serialization', () {
    test('T32: parses all six remote values', () {
      final config = AppConfig.fromMap({
        AppConfig.aiPlannerKey: 'false',
        AppConfig.graduateOptimizerKey: 'false',
        AppConfig.resourceSharingKey: 'false',
        AppConfig.campusBannerKey: 'true',
        AppConfig.campusBannerMessageKey: 'Library study hours extended',
        AppConfig.maxOptimizationCandidatesKey: '10',
      });

      expect(config.aiPlannerEnabled, isFalse);
      expect(config.graduateOptimizerEnabled, isFalse);
      expect(config.resourceSharingEnabled, isFalse);
      expect(config.campusBannerEnabled, isTrue);
      expect(config.campusBannerMessage, 'Library study hours extended');
      expect(config.maxOptimizationCandidates, 10);
    });

    test('T33: configuration round trip is preserved', () {
      const original = AppConfig(
        aiPlannerEnabled: false,
        campusBannerEnabled: true,
        campusBannerMessage: 'Campus update',
        maxOptimizationCandidates: 12,
      );

      expect(AppConfig.fromMap(original.toMap()), original);
    });

    test('T34: equal configurations have equal hashes', () {
      final first = AppConfig.fromMap({});
      const second = AppConfig();

      expect(first, second);
      expect(first.hashCode, second.hashCode);
    });

    test('T35: different configurations are not equal', () {
      const first = AppConfig();
      const second = AppConfig(aiPlannerEnabled: false);

      expect(first, isNot(second));
    });
  });

  group('Remote feature gate', () {
    test('T36: AI planner gate respects configuration', () {
      const config = AppConfig(aiPlannerEnabled: false);

      expect(
        RemoteFeatureGate.isEnabled(config, RemoteFeature.aiPlanner),
        isFalse,
      );
    });

    test('T37: graduate gate respects configuration', () {
      const config = AppConfig(graduateOptimizerEnabled: false);

      expect(
        RemoteFeatureGate.isEnabled(config, RemoteFeature.graduateOptimizer),
        isFalse,
      );
    });

    test('T38: resource gate respects configuration', () {
      const config = AppConfig(resourceSharingEnabled: false);

      expect(
        RemoteFeatureGate.isEnabled(config, RemoteFeature.resourceSharing),
        isFalse,
      );
    });

    test('T39: enabled features remain accessible', () {
      for (final feature in RemoteFeature.values) {
        expect(
          RemoteFeatureGate.isEnabled(AppConfig.defaults, feature),
          isTrue,
        );
      }
    });

    test('T40: feature names are user friendly', () {
      expect(
        RemoteFeatureGate.featureName(RemoteFeature.aiPlanner),
        'AI Study Planner',
      );

      expect(
        RemoteFeatureGate.featureName(RemoteFeature.graduateOptimizer),
        'Graduate Study Optimizer',
      );

      expect(
        RemoteFeatureGate.featureName(RemoteFeature.resourceSharing),
        'Study Resource Sharing',
      );
    });
  });
}
