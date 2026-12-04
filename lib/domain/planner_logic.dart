typedef ReviewSchedule = ({int interval, DateTime due});

ReviewSchedule nextReview(int previous, bool remembered, DateTime now) {
  if (!remembered) {
    return (interval: 0, due: now.add(const Duration(minutes: 10)));
  }
  const steps = [1, 3, 7, 14, 30];
  final interval = steps.firstWhere((n) => n > previous, orElse: () => 30);
  return (interval: interval, due: now.add(Duration(days: interval)));
}

DateTime dayOnly(DateTime time) => DateTime(time.year, time.month, time.day);

DateTime nextLessonDate(
  int weekday,
  int minute,
  DateTime now, {
  int advanceMinutes = 0,
}) {
  final local = now.toLocal();
  final delta = (weekday - local.weekday + 7) % 7;
  var lesson = DateTime(
    local.year,
    local.month,
    local.day + delta,
    minute ~/ 60,
    minute % 60,
  );
  var reminder = lesson.subtract(Duration(minutes: advanceMinutes));
  if (!reminder.isAfter(local)) {
    lesson = DateTime(
      lesson.year,
      lesson.month,
      lesson.day + 7,
      minute ~/ 60,
      minute % 60,
    );
    reminder = lesson.subtract(Duration(minutes: advanceMinutes));
  }
  return reminder;
}

({int streak, List<int> daily}) activitySummary(
  List<DateTime> events,
  DateTime now,
) {
  final today = dayOnly(now.toLocal());
  final counts = <DateTime, int>{};
  for (final event in events) {
    if (event.isAfter(now)) continue;
    final day = dayOnly(event.toLocal());
    counts[day] = (counts[day] ?? 0) + 1;
  }
  var cursor = counts.containsKey(today)
      ? today
      : DateTime(today.year, today.month, today.day - 1);
  var streak = 0;
  while (counts.containsKey(cursor)) {
    streak++;
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }
  return (
    streak: streak,
    daily: List.generate(
      7,
      (i) => counts[DateTime(today.year, today.month, today.day - 6 + i)] ?? 0,
    ),
  );
}

const monthNames = [
  'Январь',
  'Февраль',
  'Март',
  'Апрель',
  'Май',
  'Июнь',
  'Июль',
  'Август',
  'Сентябрь',
  'Октябрь',
  'Ноябрь',
  'Декабрь',
];
const shortWeekdays = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
const weekdays = [
  'Понедельник',
  'Вторник',
  'Среда',
  'Четверг',
  'Пятница',
  'Суббота',
  'Воскресенье',
];
String clock(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';
String shortDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}';
