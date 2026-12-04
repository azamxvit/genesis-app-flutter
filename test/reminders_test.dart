import 'package:flutter_test/flutter_test.dart';
import 'package:genesis_app_flutter/data/planner_repository.dart';
import 'package:genesis_app_flutter/services/reminders.dart';

void main() {
  test(
    'reminders exclude past/completed tasks, use distinct IDs and honor disable',
    () {
      final now = DateTime(2026, 12, 4, 10);
      final data = PlannerData(
        subjects: [
          {'id': 1, 'name': 'Физика', 'color': 0},
        ],
        tasks: [
          {
            'id': 1,
            'subject_id': 1,
            'title': 'Будущее',
            'due_at': DateTime(2026, 12, 4, 12).millisecondsSinceEpoch,
            'reminder_minutes': 60,
          },
          {
            'id': 2,
            'subject_id': 1,
            'title': 'Прошлое',
            'due_at': DateTime(2026, 12, 4, 9).millisecondsSinceEpoch,
            'reminder_minutes': 10,
          },
          {
            'id': 3,
            'subject_id': 1,
            'title': 'Готово',
            'due_at': DateTime(2026, 12, 4, 13).millisecondsSinceEpoch,
            'reminder_minutes': 10,
            'completed_at': now.millisecondsSinceEpoch,
          },
        ],
        lessons: [
          {
            'id': 1,
            'subject_id': 1,
            'weekday': 1,
            'start_minute': 600,
            'end_minute': 690,
            'reminder_enabled': 1,
          },
        ],
      );
      final result = buildReminderRequests(data, now);
      expect(result.length, 2);
      expect(result[0].when, DateTime(2026, 12, 4, 11));
      expect(result[1].when, DateTime(2026, 12, 7, 9, 50));
      expect(result.map((r) => r.id).toSet().length, 2);
      expect(buildReminderRequests(data, now, enabled: false), isEmpty);
    },
  );
}
