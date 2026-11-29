import 'package:flutter_test/flutter_test.dart';
import 'package:habit_tracker/data/stats.dart';

void main() {
  final today = DateTime(2026, 11, 29);
  String k(int daysAgo) =>
      dayKey(DateTime(today.year, today.month, today.day - daysAgo));

  group('currentStreak', () {
    test('counts consecutive days ending today', () {
      expect(currentStreak({k(0), k(1), k(2)}, today), 3);
    });
    test('streak survives if today is not done yet', () {
      expect(currentStreak({k(1), k(2)}, today), 2);
    });
    test('broken streak is zero', () {
      expect(currentStreak({k(2), k(3)}, today), 0);
    });
    test('empty is zero', () => expect(currentStreak({}, today), 0));
    test('works across a month boundary', () {
      final t = DateTime(2026, 3, 1);
      expect(currentStreak({'2026-03-01', '2026-02-28', '2026-02-27'}, t), 3);
    });
  });

  group('bestStreak', () {
    test('finds longest run', () {
      expect(bestStreak({k(0), k(1), k(5), k(6), k(7), k(8)}), 4);
    });
    test('empty and single', () {
      expect(bestStreak({}), 0);
      expect(bestStreak({k(3)}), 1);
    });
  });

  group('completionRate', () {
    test('counts only days since creation', () {
      final rate = completionRate(
        createdAt: {1: DateTime(2026, 11, 27)}, // 3 days possible
        done: {
          1: {k(0), k(1)},
        },
        today: today,
      );
      expect(rate, closeTo(2 / 3, 1e-9));
    });
    test('no habits is zero', () {
      expect(completionRate(createdAt: {}, done: {}, today: today), 0);
    });
  });
}
