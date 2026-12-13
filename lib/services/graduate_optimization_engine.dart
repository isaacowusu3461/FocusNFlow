import 'dart:math' as math;

import '../models/optimization_result.dart';
import '../models/optimization_metrics.dart';
import '../models/scheduling_input.dart';
import '../models/study_plan.dart';

import 'optimization_evaluator.dart';
import 'scheduling_engine.dart';
import 'scheduling_evaluator.dart';

class OptimizationException implements Exception {
  final String message;

  const OptimizationException(this.message);

  @override
  String toString() => message;
}

class GraduateOptimizationEngine {
  final SchedulingEngine schedulingEngine;
  final SchedulingEvaluator schedulingEvaluator;
  final OptimizationEvaluator optimizationEvaluator;

  static const int maximumCandidates = 24;

  const GraduateOptimizationEngine({
    this.schedulingEngine = const SchedulingEngine(),
    this.schedulingEvaluator = const SchedulingEvaluator(),
    this.optimizationEvaluator = const OptimizationEvaluator(),
  });

  // Create a different scheduling configuration without
  // changing assignments, availability or hard constraints.
  static SchedulingInput createVariant(
    SchedulingInput input, {
    required int dailyLimit,
    required int blockMinutes,
  }) {
    if (dailyLimit < input.minimumBlockMinutes ||
        dailyLimit > input.maxStudyMinutesPerDay) {
      throw ArgumentError('Invalid optimization daily limit.');
    }

    if (blockMinutes < input.minimumBlockMinutes ||
        blockMinutes > dailyLimit ||
        blockMinutes > 180) {
      throw ArgumentError('Invalid optimization block duration.');
    }

    return SchedulingInput(
      assignments: input.assignments,
      availableWindows: input.availableWindows,
      occupiedWindows: input.occupiedWindows,
      planningStart: input.planningStart,
      planningEnd: input.planningEnd,
      maxStudyMinutesPerDay: dailyLimit,
      preferredBlockMinutes: blockMinutes,
      minimumBlockMinutes: input.minimumBlockMinutes,
      breakMinutes: input.breakMinutes,
    );
  }

  // Estimate a daily workload target using the total
  // required workload and available study days.
  static int calculateBalancedDailyLimit(SchedulingInput input) {
    final availableDays = OptimizationEvaluator.availableDates(input).length;

    final requiredMinutes = input.totalRequiredMinutes;

    final minimum = math.max(15, input.minimumBlockMinutes);

    if (availableDays == 0 || requiredMinutes == 0) {
      return input.maxStudyMinutesPerDay;
    }

    final average = (requiredMinutes / availableDays).ceil();

    // Round upward to the next 15-minute interval.
    final rounded = ((average + 14) ~/ 15) * 15;

    return rounded.clamp(minimum, input.maxStudyMinutesPerDay).toInt();
  }

  static List<int> dailyLimitOptions(SchedulingInput input) {
    final minimum = math.max(15, input.minimumBlockMinutes);

    final maximum = input.maxStudyMinutesPerDay;

    final balanced = calculateBalancedDailyLimit(input);

    final values = <int>{
      maximum,
      balanced,
      (maximum * 0.75).ceil(),
      (maximum * 0.50).ceil(),
      balanced + 30,
    };

    return values
        .map((value) => value.clamp(minimum, maximum).toInt())
        .toSet()
        .toList()
      ..sort((first, second) => second.compareTo(first));
  }

  static List<int> blockDurationOptions(SchedulingInput input, int dailyLimit) {
    final minimum = input.minimumBlockMinutes;
    final maximum = math.min(180, dailyLimit);

    final preferred = input.preferredBlockMinutes;

    final values = <int>{
      preferred,
      preferred ~/ 2,
      preferred + 30,
      minimum,
      30,
      60,
      90,
    };

    return values
        .map((value) => value.clamp(minimum, maximum).toInt())
        .toSet()
        .toList()
      ..sort((first, second) {
        final firstDistance = (first - preferred).abs();
        final secondDistance = (second - preferred).abs();

        final distanceComparison = firstDistance.compareTo(secondDistance);

        if (distanceComparison != 0) {
          return distanceComparison;
        }

        return first.compareTo(second);
      });
  }

  OptimizationCandidate evaluateCandidate({
    required String name,
    required String description,
    required SchedulingInput originalInput,
    required StudyPlan plan,
  }) {
    // Always validate against the original input.
    final validation = schedulingEvaluator.evaluate(originalInput, plan);

    final metrics = optimizationEvaluator.evaluate(
      input: originalInput,
      plan: plan,
      constraintViolations: validation.totalViolations,
    );

    return OptimizationCandidate(
      name: name,
      description: description,
      plan: plan,
      metrics: metrics,
    );
  }

  OptimizationCandidate _generateCandidate({
    required String name,
    required String description,
    required SchedulingInput originalInput,
    required SchedulingInput configuration,
    required SchedulingStrategy strategy,
  }) {
    final plan = schedulingEngine.generate(configuration, strategy: strategy);

    return evaluateCandidate(
      name: name,
      description: description,
      originalInput: originalInput,
      plan: plan,
    );
  }

  // Select only feasible candidates. When two candidates
  // have identical metrics, retain the earlier candidate.
  static OptimizationCandidate selectBest(
    List<OptimizationCandidate> candidates,
  ) {
    OptimizationCandidate? best;

    for (final candidate in candidates) {
      if (!candidate.isFeasible) {
        continue;
      }

      if (best == null ||
          OptimizationMetrics.compare(candidate.metrics, best.metrics) < 0) {
        best = candidate;
      }
    }

    if (best == null) {
      throw const OptimizationException(
        'No feasible study schedule could be generated.',
      );
    }

    return best;
  }

  static String _configurationKey({
    required SchedulingStrategy strategy,
    required int dailyLimit,
    required int blockMinutes,
  }) {
    return '${strategy.name}:$dailyLimit:$blockMinutes';
  }

  static List<String> buildExplanations({
    required OptimizationCandidate baseline,
    required OptimizationCandidate intelligent,
    required OptimizationCandidate selected,
    required int candidateCount,
    required int rejectedCount,
  }) {
    final explanations = <String>[
      'Evaluated $candidateCount scheduling candidates.',
      'Rejected $rejectedCount candidates containing '
          'hard constraint violations.',
      'Selected ${selected.name}.',
      selected.description,
    ];

    final comparison = OptimizationMetrics.compare(
      selected.metrics,
      baseline.metrics,
    );

    if (comparison < 0) {
      explanations.add(
        'The selected schedule improves the defined '
        'optimization objectives compared with the '
        'deadline-first baseline.',
      );
    } else if (comparison == 0) {
      explanations.add(
        'The selected schedule matches the baseline '
        'according to the optimization objectives.',
      );
    }

    if (OptimizationMetrics.compare(selected.metrics, intelligent.metrics) <
        0) {
      explanations.add(
        'The selected schedule also improves upon '
        'the original intelligent scheduling strategy.',
      );
    }

    final extraMinutes =
        selected.metrics.scheduledMinutes - baseline.metrics.scheduledMinutes;

    if (extraMinutes > 0) {
      explanations.add(
        '$extraMinutes additional study minutes were scheduled.',
      );
    }

    final riskReduction =
        (baseline.metrics.deadlineRisk - selected.metrics.deadlineRisk) * 100;

    if (riskReduction > 0.000001) {
      explanations.add(
        'Deadline risk decreased by '
        '${riskReduction.toStringAsFixed(2)} '
        'percentage points.',
      );
    }

    final balanceReduction =
        baseline.metrics.workloadImbalance - selected.metrics.workloadImbalance;

    if (balanceReduction > 0.000001) {
      explanations.add(
        'Daily workload imbalance decreased by '
        '${balanceReduction.toStringAsFixed(2)} minutes.',
      );
    } else if (balanceReduction < -0.000001) {
      explanations.add(
        'Daily workload imbalance increased because '
        'higher-priority optimization objectives '
        'were preferred.',
      );
    }

    if (selected.metrics.unscheduledMinutes > 0) {
      explanations.add(
        '${selected.metrics.unscheduledMinutes} minutes '
        'remain unscheduled because of workload or '
        'scheduling constraints.',
      );
    } else {
      explanations.add('All required study workload was scheduled.');
    }

    explanations.add(
      'The selected schedule is feasible according '
      'to the scheduling constraint evaluator.',
    );

    explanations.add(
      'This bounded heuristic search does not '
      'guarantee a globally optimal schedule.',
    );

    return explanations;
  }

  OptimizationResult optimize(
    SchedulingInput input, {
    int candidateLimit = maximumCandidates,
  }) {
    // Always preserve the two original scheduling strategies.
    final effectiveLimit = candidateLimit
        .clamp(2, maximumCandidates)
        .toInt();

    final stopwatch = Stopwatch()..start();

    final candidates = <OptimizationCandidate>[];
    final evaluatedConfigurations = <String>{};

    final baseline = _generateCandidate(
      name: 'Deadline-first baseline',
      description: 'Original deadline-first scheduling configuration.',
      originalInput: input,
      configuration: input,
      strategy: SchedulingStrategy.deadlineFirst,
    );

    candidates.add(baseline);

    evaluatedConfigurations.add(
      _configurationKey(
        strategy: SchedulingStrategy.deadlineFirst,
        dailyLimit: input.maxStudyMinutesPerDay,
        blockMinutes: input.preferredBlockMinutes,
      ),
    );

    final intelligent = _generateCandidate(
      name: 'Intelligent scheduler',
      description: 'Original intelligent scheduling configuration.',
      originalInput: input,
      configuration: input,
      strategy: SchedulingStrategy.intelligent,
    );

    candidates.add(intelligent);

    evaluatedConfigurations.add(
      _configurationKey(
        strategy: SchedulingStrategy.intelligent,
        dailyLimit: input.maxStudyMinutesPerDay,
        blockMinutes: input.preferredBlockMinutes,
      ),
    );

    final hasWorkload = input.pendingAssignments.isNotEmpty;

    final hasAvailability = OptimizationEvaluator.availableDates(input)
        .isNotEmpty;

    if (hasWorkload && hasAvailability) {
      final dailyLimits = dailyLimitOptions(input);

      // Interleave daily limits so the candidate budget
      // is not consumed by only one daily configuration.
      final options = {
        for (final dailyLimit in dailyLimits)
          dailyLimit: blockDurationOptions(input, dailyLimit),
      };

      final largestOptionCount = options.values
          .map((values) => values.length)
          .reduce(math.max);

      search:
      for (var index = 0; index < largestOptionCount; index++) {
        for (final dailyLimit in dailyLimits) {
          final durations = options[dailyLimit]!;

          if (index >= durations.length) continue;

          final blockMinutes = durations[index];

          for (final strategy in SchedulingStrategy.values) {
            if (candidates.length >= effectiveLimit) {
              break search;
            }

            final key = _configurationKey(
              strategy: strategy,
              dailyLimit: dailyLimit,
              blockMinutes: blockMinutes,
            );

            if (!evaluatedConfigurations.add(key)) {
              continue;
            }

            final configuration = createVariant(
              input,
              dailyLimit: dailyLimit,
              blockMinutes: blockMinutes,
            );

            final strategyName = strategy == SchedulingStrategy.intelligent
                ? 'Intelligent'
                : 'Deadline-first';

            final candidate = _generateCandidate(
              name:
                  '$strategyName: '
                  '${dailyLimit}m daily, '
                  '${blockMinutes}m blocks',
              description:
                  'Alternative configuration using '
                  'a daily target of $dailyLimit minutes '
                  'and preferred blocks of '
                  '$blockMinutes minutes.',
              originalInput: input,
              configuration: configuration,
              strategy: strategy,
            );

            candidates.add(candidate);
          }
        }
      }
    }

    final selected = selectBest(candidates);

    final rejectedCount = candidates
        .where((candidate) => !candidate.isFeasible)
        .length;

    final explanations = buildExplanations(
      baseline: baseline,
      intelligent: intelligent,
      selected: selected,
      candidateCount: candidates.length,
      rejectedCount: rejectedCount,
    );

    stopwatch.stop();

    return OptimizationResult(
      baseline: baseline,
      intelligent: intelligent,
      selected: selected,
      candidates: candidates,
      explanations: explanations,
      executionMicroseconds: stopwatch.elapsedMicroseconds,
    );
  }
}
