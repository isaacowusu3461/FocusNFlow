import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/evaluation/evaluation_dataset.dart';
import 'package:focusnflow/evaluation/evaluation_runner.dart';

void main() {
  test('Execute graduate scheduling evaluation and export results', () {
    const runner = EvaluationRunner();

    final report = runner.run();

    expect(report.scenarioCount, 20);
    expect(report.feasibleCount, 20);
    expect(report.worseCount, 0);

    final directory = Directory('docs/ai/evaluation');

    directory.createSync(recursive: true);

    const encoder = JsonEncoder.withIndent('  ');

    File('${directory.path}/dataset.json')
        .writeAsStringSync('${encoder.convert(EvaluationDataset.toJson())}\n');

    File('${directory.path}/results.json')
        .writeAsStringSync('${encoder.convert(report.toJson())}\n');

    File('${directory.path}/results.csv').writeAsStringSync(report.toCsv());

    File('${directory.path}/RESULTS.md').writeAsStringSync(report.toMarkdown());

    stdout.writeln();
    stdout.writeln('GRADUATE EVALUATION COMPLETED');
    stdout.writeln('================================');
    stdout.writeln('Scenarios: ${report.scenarioCount}');
    stdout.writeln('Feasible: ${report.feasibleCount}');
    stdout.writeln('Improved: ${report.improvedCount}');
    stdout.writeln('Matched: ${report.matchedCount}');
    stdout.writeln('Worse: ${report.worseCount}');
    stdout.writeln('Candidates: ${report.totalCandidates}');
    stdout.writeln('Rejected: ${report.rejectedCandidates}');
    stdout.writeln();
    stdout.writeln(encoder.convert(report.summary()));
    stdout.writeln();
    stdout.writeln('Generated evidence files:');
    stdout.writeln('${directory.path}/dataset.json');
    stdout.writeln('${directory.path}/results.json');
    stdout.writeln('${directory.path}/results.csv');
    stdout.writeln('${directory.path}/RESULTS.md');
  }, skip: Platform.environment['RUN_GRADUATE_EVALUATION'] != '1');
}
