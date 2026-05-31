import 'package:flutter_test/flutter_test.dart';
import 'package:ftl/models/task.dart';
import 'package:ftl/models/user_settings.dart';
import 'package:ftl/services/priority.dart';

Task _t({
  required String id,
  DateTime? deadline,
  int importance = 2,
  int estimatedMinutes = 30,
}) =>
    Task(
      id: id,
      title: id,
      deadline: deadline,
      importance: importance,
      estimatedMinutes: estimatedMinutes,
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  group('computePriorityScore', () {
    const w = PriorityWeights();
    final now = DateTime(2026, 5, 31, 12, 0);

    test('no deadline → urgency 0.3', () {
      final score = computePriorityScore(_t(id: 'a'), w, now: now);
      // 0.5*0.3 + 0.35*0.5 + 0.15*((1 - 30/240)) = 0.15 + 0.175 + 0.13125 = ~0.456
      expect(score, closeTo(0.45625, 1e-6));
    });

    test('overdue deadline → urgency 1', () {
      final score = computePriorityScore(
        _t(id: 'b', deadline: now.subtract(const Duration(hours: 4))),
        w,
        now: now,
      );
      expect(score, greaterThan(0.6));
    });

    test('high importance moves the score up', () {
      final low = computePriorityScore(_t(id: 'lo', importance: 1), w, now: now);
      final high = computePriorityScore(_t(id: 'hi', importance: 3), w, now: now);
      expect(high, greaterThan(low));
    });

    test('shorter duration → slightly higher score', () {
      final short = computePriorityScore(_t(id: 's', estimatedMinutes: 15), w, now: now);
      final long = computePriorityScore(_t(id: 'l', estimatedMinutes: 200), w, now: now);
      expect(short, greaterThan(long));
    });
  });

  group('prioritize', () {
    test('returns top5 of size min(5, n), rest in backlog', () {
      const w = PriorityWeights();
      final now = DateTime(2026, 5, 31);
      final tasks = List.generate(
        7,
        (i) => _t(
          id: 't$i',
          deadline: now.add(Duration(hours: i + 1)),
          importance: 3 - (i % 3),
        ),
      );
      final result = prioritize(tasks, w, now: now);
      expect(result.top5.length, 5);
      expect(result.backlog.length, 2);
      // Score is monotonically decreasing across the combined list.
      final combined = [...result.top5, ...result.backlog];
      for (var i = 0; i < combined.length - 1; i++) {
        expect(combined[i].priorityScore,
            greaterThanOrEqualTo(combined[i + 1].priorityScore));
      }
    });

    test('fewer than 5 tasks → backlog empty', () {
      const w = PriorityWeights();
      final tasks = List.generate(3, (i) => _t(id: 't$i'));
      final result = prioritize(tasks, w, now: DateTime(2026, 5, 31));
      expect(result.top5.length, 3);
      expect(result.backlog, isEmpty);
    });
  });
}
