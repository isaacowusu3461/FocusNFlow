class AppConfig {
  static const String aiPlannerKey = 'ai_planner_enabled';
  static const String graduateOptimizerKey = 'graduate_optimizer_enabled';
  static const String resourceSharingKey = 'resource_sharing_enabled';
  static const String campusBannerKey = 'campus_banner_enabled';
  static const String campusBannerMessageKey = 'campus_banner_message';
  static const String maxOptimizationCandidatesKey =
      'max_optimization_candidates';

  static const int minimumCandidates = 2;
  static const int maximumCandidates = 24;
  static const int maximumBannerLength = 200;

  static const String defaultBannerMessage = 'Welcome to FocusNFlow';

  final bool aiPlannerEnabled;
  final bool graduateOptimizerEnabled;
  final bool resourceSharingEnabled;
  final bool campusBannerEnabled;
  final String campusBannerMessage;
  final int maxOptimizationCandidates;

  const AppConfig({
    this.aiPlannerEnabled = true,
    this.graduateOptimizerEnabled = true,
    this.resourceSharingEnabled = true,
    this.campusBannerEnabled = false,
    this.campusBannerMessage = defaultBannerMessage,
    this.maxOptimizationCandidates = maximumCandidates,
  });

  static const AppConfig defaults = AppConfig();

  // Used when Firebase has not downloaded a configuration yet.
  static const Map<String, dynamic> firebaseDefaults = {
    aiPlannerKey: true,
    graduateOptimizerKey: true,
    resourceSharingKey: true,
    campusBannerKey: false,
    campusBannerMessageKey: defaultBannerMessage,
    maxOptimizationCandidatesKey: maximumCandidates,
  };

  factory AppConfig.fromMap(Map<String, dynamic> values) {
    return AppConfig(
      aiPlannerEnabled: parseBoolean(values[aiPlannerKey], fallback: true),
      graduateOptimizerEnabled: parseBoolean(
        values[graduateOptimizerKey],
        fallback: true,
      ),
      resourceSharingEnabled: parseBoolean(
        values[resourceSharingKey],
        fallback: true,
      ),
      campusBannerEnabled: parseBoolean(
        values[campusBannerKey],
        fallback: false,
      ),
      campusBannerMessage: sanitizeBanner(values[campusBannerMessageKey]),
      maxOptimizationCandidates: sanitizeCandidateLimit(
        values[maxOptimizationCandidatesKey],
      ),
    );
  }

  static bool parseBoolean(dynamic value, {required bool fallback}) {
    if (value is bool) {
      return value;
    }

    if (value is String) {
      final normalized = value.trim().toLowerCase();

      if (normalized == 'true' || normalized == '1') {
        return true;
      }

      if (normalized == 'false' || normalized == '0') {
        return false;
      }
    }

    return fallback;
  }

  // Keep the search bounded and preserve both baseline strategies.
  static int sanitizeCandidateLimit(dynamic value) {
    int? parsed;

    if (value is int) {
      parsed = value;
    } else if (value is double && value.isFinite) {
      parsed = value.toInt();
    } else if (value is String) {
      parsed = int.tryParse(value.trim());
    }

    if (parsed == null) {
      return maximumCandidates;
    }

    return parsed.clamp(minimumCandidates, maximumCandidates).toInt();
  }

  static String sanitizeBanner(dynamic value) {
    if (value is! String) {
      return defaultBannerMessage;
    }

    final message = value.trim();

    if (message.isEmpty) {
      return defaultBannerMessage;
    }

    final characters = message.runes.toList();

    if (characters.length > maximumBannerLength) {
      return String.fromCharCodes(characters.take(maximumBannerLength));
    }

    return message;
  }

  bool get shouldShowCampusBanner =>
      campusBannerEnabled && campusBannerMessage.isNotEmpty;

  Map<String, dynamic> toMap() {
    return {
      aiPlannerKey: aiPlannerEnabled,
      graduateOptimizerKey: graduateOptimizerEnabled,
      resourceSharingKey: resourceSharingEnabled,
      campusBannerKey: campusBannerEnabled,
      campusBannerMessageKey: campusBannerMessage,
      maxOptimizationCandidatesKey: maxOptimizationCandidates,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AppConfig &&
            aiPlannerEnabled == other.aiPlannerEnabled &&
            graduateOptimizerEnabled == other.graduateOptimizerEnabled &&
            resourceSharingEnabled == other.resourceSharingEnabled &&
            campusBannerEnabled == other.campusBannerEnabled &&
            campusBannerMessage == other.campusBannerMessage &&
            maxOptimizationCandidates == other.maxOptimizationCandidates;
  }

  @override
  int get hashCode => Object.hash(
    aiPlannerEnabled,
    graduateOptimizerEnabled,
    resourceSharingEnabled,
    campusBannerEnabled,
    campusBannerMessage,
    maxOptimizationCandidates,
  );
}
