import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../data/planner_repository.dart';
import '../domain/planner_logic.dart';

class ReminderRequest {
  const ReminderRequest(
    this.id,
    this.title,
    this.body,
    this.when, {
    this.weekly = false,
  });
  final int id;
  final String title, body;
  final DateTime when;
  final bool weekly;
}

List<ReminderRequest> buildReminderRequests(
  PlannerData data,
  DateTime now, {
  bool enabled = true,
}) {
  if (!enabled) return [];
  final requests = <ReminderRequest>[];
  for (final task in data.tasks) {
    if (task['completed_at'] != null || task['reminder_minutes'] == null) {
      continue;
    }
    final when = moment(
      task,
      'due_at',
    ).subtract(Duration(minutes: number(task, 'reminder_minutes')));
    if (!when.isAfter(now)) continue;
    requests.add(
      ReminderRequest(
        number(task, 'id') * 2,
        words(task, 'title'),
        words(data.subject(task['subject_id']), 'name'),
        when,
      ),
    );
  }
  for (final lesson in data.lessons) {
    if (number(lesson, 'reminder_enabled') != 1) continue;
    requests.add(
      ReminderRequest(
        number(lesson, 'id') * 2 + 1,
        words(data.subject(lesson['subject_id']), 'name'),
        'Занятие через 10 минут · ${words(lesson, 'location')}',
        nextLessonDate(
          number(lesson, 'weekday'),
          number(lesson, 'start_minute'),
          now,
          advanceMinutes: 10,
        ),
        weekly: true,
      ),
    );
  }
  requests.sort((a, b) => a.when.compareTo(b.when));
  return requests.take(64).toList();
}

abstract class ReminderService {
  Future<bool> enabled();
  Future<bool> requestPermission();
  Future<void> sync(List<ReminderRequest> requests);
}

/// Preview hosts without Android notifications can still use the planner.
class SilentReminders implements ReminderService {
  @override
  Future<bool> enabled() async => false;
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<void> sync(List<ReminderRequest> requests) async {}
}

class AndroidReminders implements ReminderService {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _initialization;
  Future<void> _initialize() => _initialization ??= _setup();
  Future<void> _setup() async {
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
    );
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  @override
  Future<bool> enabled() async {
    await _initialize();
    return await _android?.areNotificationsEnabled() ?? false;
  }

  @override
  Future<bool> requestPermission() async {
    await _initialize();
    return await _android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> sync(List<ReminderRequest> requests) async {
    await _initialize();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await _plugin.cancelAll();
    if (!await enabled()) return;
    for (final request in requests) {
      await _plugin.zonedSchedule(
        request.id,
        request.title,
        request.body,
        tz.TZDateTime.from(request.when, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'study_reminders',
            'Учебные напоминания',
            channelDescription: 'Занятия и сроки заданий',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: request.weekly
            ? DateTimeComponents.dayOfWeekAndTime
            : null,
      );
    }
  }
}
