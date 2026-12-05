// Checks that the client's ranking matches shared/priority_cases.json, the same
// fixture the Cloud Functions tests use, so the app and the rebalanceTiers
// trigger always agree on what belongs in the top 5.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ftl/models/task.dart';
import 'package:ftl/models/user_settings.dart';
import 'package:ftl/services/priority.dart';

void main() {
  // flutter test runs from the ftl/ package folder.
  final fixture = jsonDecode(File('../shared/priority_cases.json').readAsStringSync())
      as Map<String, dynamic>;
  final now = DateTime.parse(fixture['now'] as String);

  Task toTask(Map<String, dynamic> c) => Task(
        id: c['id'] as String,
        title: c['id'] as String,
        deadline: c['deadlineInHours'] == null
            ? null
            : now.add(Duration(
                milliseconds: ((c['deadlineInHours'] as num) * 3600000).round())),
        importance: (c['importance'] as num?)?.toInt() ?? 2,
        estimatedMinutes: (c['estimatedMinutes'] as num?)?.toInt() ?? 30,
        createdAt: now.subtract(Duration(minutes: (c['createdMinutesAgo'] as num?)?.toInt() ?? 0)),
      );

  final scoreCases = (fixture['scoreCases'] as List).cast<Map<String, dynamic>>();

  group('score parity with Cloud Functions', () {
    for (final c in scoreCases) {
      test('default weights: ${c['id']}', () {
        final score = computePriorityScore(toTask(c), const PriorityWeights(), now: now);
        expect(score, closeTo((c['expectedScore'] as num).toDouble(), 1e-9));
      });
    }

    test('custom weights', () {
      final custom = fixture['customWeights'] as Map<String, dynamic>;
      final weights = PriorityWeights.fromMap(custom['weights'] as Map<String, dynamic>);
      final byId = {for (final c in scoreCases) c['id']: c};
      for (final c in (custom['cases'] as List).cast<Map<String, dynamic>>()) {
        final score = computePriorityScore(toTask(byId[c['id']]!), weights, now: now);
        expect(score, closeTo((c['expectedScore'] as num).toDouble(), 1e-9), reason: '${c['id']}');
      }
    });
  });

  test('ordering parity with Cloud Functions', () {
    final ordering = fixture['orderingCase'] as Map<String, dynamic>;
    final tasks = (ordering['tasks'] as List).cast<Map<String, dynamic>>().map(toTask).toList();

    final result = prioritize(tasks, const PriorityWeights(), now: now);

    expect(result.top5.map((t) => t.id).toList(), ordering['expectedTop5']);
    expect(result.backlog.map((t) => t.id).toList(), ordering['expectedBacklog']);
  });
}
