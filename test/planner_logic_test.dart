import 'package:flutter_test/flutter_test.dart';
import 'package:genesis_app_flutter/domain/planner_logic.dart';

void main() {
  test(
    'review grows through intervals and failed recall returns in ten minutes',
    () {
      final now = DateTime.utc(2026, 12, 4, 10);
      for (final pair in [
        (0, 1),
        (1, 3),
        (3, 7),
        (7, 14),
        (14, 30),
        (30, 30),
      ]) {
        final result = nextReview(pair.$1, true, now);
        expect(result.interval, pair.$2);
        expect(result.due, now.add(Duration(days: pair.$2)));
      }
      expect(nextReview(14, false, now).due, DateTime.utc(2026, 12, 4, 10, 10));
    },
  );
  test('next lesson wraps Sunday and subtracts reminder before Monday', () {
    final now = DateTime(2026, 12, 6, 23, 59);
    expect(
      nextLessonDate(1, 5, now, advanceMinutes: 10),
      DateTime(2026, 12, 13, 23, 55),
    );
    expect(nextLessonDate(1, 600, now), DateTime(2026, 12, 7, 10));
  });
  test('streak can end yesterday and excludes future activity', () {
    final now = DateTime(2026, 12, 4, 12);
    final result = activitySummary([
      DateTime(2026, 12, 3, 13),
      DateTime(2026, 12, 2, 9),
      DateTime(2026, 12, 2, 14),
      DateTime(2026, 12, 6),
    ], now);
    expect(result.streak, 2);
    expect(result.daily, [0, 0, 0, 0, 2, 1, 0]);
  });
}
