import 'package:flutter/foundation.dart';
import '../data/planner_repository.dart';
import '../services/reminders.dart';

class PlannerController extends ChangeNotifier {
  PlannerController(this.repository, this.reminders, {DateTime Function()? now})
    : now = now ?? DateTime.now;
  final PlannerRepository repository;
  final ReminderService reminders;
  final DateTime Function() now;
  PlannerData data = const PlannerData();
  bool ready = false, busy = false, notificationsAllowed = false;
  String? error, reminderError;
  bool _disposed = false;
  bool get remindersOn => data.settings['reminders'] == '1';
  String get name => data.settings['name'] ?? 'студент';
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    if (busy) return;
    busy = true;
    _notify();
    try {
      data = await repository.readAll();
      ready = true;
      error = null;
      await _sync();
    } catch (_) {
      error = 'Не удалось открыть данные. Попробуйте ещё раз.';
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> _sync() async {
    try {
      notificationsAllowed = await reminders.enabled();
      await reminders.sync(
        buildReminderRequests(data, now(), enabled: remindersOn),
      );
      reminderError = null;
    } catch (_) {
      reminderError =
          'Данные сохранены, но напоминания не обновились. Повторите попытку в профиле.';
    }
  }

  Future<T> _write<T>(Future<T> Function() action) async {
    if (busy) throw StateError('Дождитесь сохранения');
    busy = true;
    error = null;
    _notify();
    try {
      final result = await action();
      data = await repository.readAll();
      await _sync();
      return result;
    } catch (_) {
      error = 'Не удалось сохранить изменения. Попробуйте ещё раз.';
      rethrow;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<int> save(String table, RecordRow row) =>
      _write(() => repository.save(table, row));
  Future<void> remove(String table, int id) =>
      _write(() => repository.remove(table, id));
  Future<void> toggleTask(RecordRow task) => _write(() async {
    await repository.save('tasks', {
      'id': task['id'],
      'completed_at': task['completed_at'] == null
          ? now().millisecondsSinceEpoch
          : null,
    });
  });
  Future<void> reviewCard(int id, bool remembered) =>
      _write(() => repository.review(id, remembered, now()));
  Future<void> loadExamples() => _write(() => repository.addExamples(now()));
  Future<void> setName(String name) => _write(
    () => repository.setSetting(
      'name',
      name.trim().isEmpty ? 'студент' : name.trim(),
    ),
  );
  Future<void> setReminders(bool enabled) async {
    String? permissionError;
    if (enabled) {
      try {
        notificationsAllowed = await reminders.requestPermission();
      } catch (_) {
        permissionError =
            'Не удалось запросить разрешение Android. Учебные данные сохранены. Повторите запрос в профиле.';
      }
    }
    await _write(() => repository.setSetting('reminders', enabled ? '1' : '0'));
    if (permissionError != null) {
      reminderError = permissionError;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
