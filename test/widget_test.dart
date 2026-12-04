// Compatibility with Flutter versions before the Material package extraction.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:genesis_app_flutter/data/planner_repository.dart';
import 'package:genesis_app_flutter/app/planner_controller.dart';
import 'package:genesis_app_flutter/services/reminders.dart';
import 'package:genesis_app_flutter/ui/planner_app.dart';
import 'package:genesis_app_flutter/ui/home_screen.dart';

void main() {
  late PlannerRepository repo;
  late PlannerController controller;
  setUp(() async {
    sqfliteFfiInit();
    repo = await PlannerRepository.open(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    controller = PlannerController(repo, SilentReminders());
    await controller.load();
  });
  tearDown(() async {
    controller.dispose();
    await repo.close();
  });

  testWidgets('empty planner navigates all reference tabs without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(PlannerApp(controller: controller));
    await tester.pumpAndSettle();
    expect(find.text('Твои занятия'), findsOneWidget);
    for (final label in ['Задания', 'Расписание', 'Профиль', 'Главная']) {
      await tester.tap(find.byTooltip(label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('user creates a subject and task then completes it', (
    tester,
  ) async {
    await tester.pumpWidget(PlannerApp(controller: controller));
    await tester.tap(find.byTooltip('Профиль'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Добавить предмет'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Название предмета'),
      'Математика',
    );
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(controller.data.subjects.single['name'], 'Математика');
    await tester.tap(find.byTooltip('Задания'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Добавить'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Название задания'),
      'Решить задачи',
    );
    await tester.ensureVisible(find.text('Сохранить'));
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Решить задачи'), findsOneWidget);
    await tester.tap(find.byTooltip('Выполнить задание'));
    await tester.pumpAndSettle();
    expect(controller.data.tasks.single['completed_at'], isNotNull);
  });

  testWidgets('review reveals an answer and persists only one grade', (
    tester,
  ) async {
    final subject = await controller.save('subjects', {
      'name': 'Физика',
      'color': 1,
    });
    await controller.save('flashcards', {
      'subject_id': subject,
      'question': 'Формула силы?',
      'answer': 'F = ma',
    });
    await tester.pumpWidget(PlannerApp(controller: controller));
    await tester.tap(find.byTooltip('Задания'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Карточки'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Начать повторение'));
    await tester.pumpAndSettle();
    expect(find.text('F = ma'), findsNothing);
    await tester.tap(find.text('Показать ответ'));
    await tester.pumpAndSettle();
    expect(find.text('F = ma'), findsOneWidget);
    await tester.tap(find.text('Помню'));
    await tester.pumpAndSettle();
    expect(controller.data.history.length, 1);
    expect(find.text('Повторение завершено'), findsOneWidget);
  });

  testWidgets('long subject names fit review header on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final subject = await controller.save('subjects', {
      'name':
          'Математическое моделирование и архитектура вычислительных систем',
      'color': 0,
    });
    await controller.save('flashcards', {
      'subject_id': subject,
      'question': 'Что такое модель?',
      'answer': 'Описание свойств системы.',
    });
    await tester.pumpWidget(PlannerApp(controller: controller));
    await tester.tap(find.byTooltip('Задания'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Карточки'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Начать повторение'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('editing a task preserves the global reminder opt-out', (
    tester,
  ) async {
    final subject = await controller.save('subjects', {
      'name': 'История',
      'color': 0,
    });
    await controller.save('tasks', {
      'subject_id': subject,
      'title': 'Прочитать главу',
      'due_at': DateTime.now()
          .add(const Duration(days: 2))
          .millisecondsSinceEpoch,
      'reminder_minutes': 10,
    });
    await controller.setReminders(true);
    await controller.setReminders(false);
    await tester.pumpWidget(PlannerApp(controller: controller));
    await tester.tap(find.byTooltip('Задания'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Прочитать главу'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Название задания'),
      'Прочитать две главы',
    );
    await tester.ensureVisible(find.text('Сохранить'));
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(controller.remindersOn, isFalse);
    expect(controller.data.tasks.single['reminder_minutes'], 10);
    expect(controller.data.tasks.single['title'], 'Прочитать две главы');
  });

  testWidgets('notification permission exceptions cannot discard a new task', (
    tester,
  ) async {
    controller.dispose();
    controller = PlannerController(repo, _BrokenPermission());
    await controller.load();
    await controller.save('subjects', {'name': 'Физика', 'color': 0});
    await tester.pumpWidget(PlannerApp(controller: controller));
    await tester.tap(find.byTooltip('Задания'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Добавить'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Название задания'),
      'Сохранить несмотря на ошибку ОС',
    );
    final reminder = find.widgetWithText(
      DropdownButtonFormField<int>,
      'Напоминание',
    );
    await tester.ensureVisible(reminder);
    await tester.tap(reminder);
    await tester.pumpAndSettle();
    await tester.tap(find.text('За 10 минут').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Сохранить'));
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(
      controller.data.tasks.single['title'],
      'Сохранить несмотря на ошибку ОС',
    );
    expect(controller.reminderError, isNotNull);
  });

  testWidgets('home shortcuts explicitly select cards or tasks', (
    tester,
  ) async {
    final subject = await controller.save('subjects', {
      'name': 'Физика',
      'color': 0,
    });
    await controller.save('tasks', {
      'subject_id': subject,
      'title': 'Решить задачи',
      'due_at': DateTime.now().millisecondsSinceEpoch,
    });
    await controller.save('flashcards', {
      'subject_id': subject,
      'question': 'Вопрос',
      'answer': 'Ответ',
    });
    await tester.pumpWidget(PlannerApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Повторение материала'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Повторение материала'));
    await tester.pumpAndSettle();
    expect(find.text('Начать повторение'), findsOneWidget);
    await tester.tap(find.byTooltip('Главная'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Все'));
    await tester.pumpAndSettle();
    expect(find.text('Решить задачи'), findsOneWidget);
  });

  testWidgets('a task due earlier today is marked overdue', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TaskCard(
            task: {
              'title': 'Задание',
              'due_at': DateTime(2026, 12, 4, 9).millisecondsSinceEpoch,
            },
            subject: {'name': 'Физика', 'color': 0},
            now: DateTime(2026, 12, 4, 10),
            onTap: () {},
          ),
        ),
      ),
    );
    expect(find.text('Просрочено'), findsOneWidget);
  });
}

class _BrokenPermission extends ReminderService {
  @override
  Future<bool> enabled() async => false;
  @override
  Future<bool> requestPermission() async =>
      throw StateError('Android permission service unavailable');
  @override
  Future<void> sync(List<ReminderRequest> requests) async {}
}
