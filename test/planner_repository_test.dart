import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:genesis_app_flutter/data/planner_repository.dart';

void main() {
  late PlannerRepository repo;
  setUp(() async {
    sqfliteFfiInit();
    repo = await PlannerRepository.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });
  tearDown(() => repo.close());
  test(
    'SQLite persists edits and completed tasks across file reopen',
    () async {
      final directory = await Directory.systemTemp.createTemp('planner-test');
      final path = '${directory.path}/planner.db';
      final disk = await PlannerRepository.open(
        factory: databaseFactoryFfi,
        path: path,
      );
      final subject = await disk.save('subjects', {
        'name': 'Математика',
        'color': 0,
      });
      final task = await disk.save('tasks', {
        'subject_id': subject,
        'title': 'Задачи',
        'due_at': 1800000000000,
      });
      await disk.save('tasks', {
        'id': task,
        'title': 'Глава 2',
        'completed_at': 1790000000000,
      });
      await disk.close();
      final reopened = await PlannerRepository.open(
        factory: databaseFactoryFfi,
        path: path,
      );
      final data = await reopened.readAll();
      expect(data.tasks.single['title'], 'Глава 2');
      expect(data.tasks.single['completed_at'], 1790000000000);
      expect(data.subjects.single['name'], 'Математика');
      await reopened.close();
      await directory.delete(recursive: true);
    },
  );
  test(
    'review commits history and interval together; deleting subject cascades',
    () async {
      final subject = await repo.save('subjects', {
        'name': 'Физика',
        'color': 1,
      });
      final card = await repo.save('flashcards', {
        'subject_id': subject,
        'question': 'Сила?',
        'answer': 'ma',
      });
      await repo.save('lessons', {
        'subject_id': subject,
        'weekday': 1,
        'start_minute': 600,
        'end_minute': 690,
      });
      await repo.save('tasks', {
        'subject_id': subject,
        'title': 'Лабораторная',
        'due_at': 1800000000000,
      });
      final now = DateTime.utc(2026, 12, 4, 10);
      await repo.review(card, true, now);
      var data = await repo.readAll();
      expect(data.flashcards.single['interval_days'], 1);
      expect(
        data.flashcards.single['next_review_at'],
        DateTime.utc(2026, 12, 5, 10).millisecondsSinceEpoch,
      );
      expect(data.history.single['remembered'], 1);
      await repo.review(card, false, now);
      data = await repo.readAll();
      expect(data.flashcards.single['interval_days'], 0);
      expect(
        data.flashcards.single['next_review_at'],
        DateTime.utc(2026, 12, 4, 10, 10).millisecondsSinceEpoch,
      );
      await repo.remove('subjects', subject);
      data = await repo.readAll();
      expect([
        ...data.tasks,
        ...data.lessons,
        ...data.flashcards,
        ...data.history,
      ], isEmpty);
    },
  );
  test(
    'blank names and backwards lessons are rejected without writes',
    () async {
      await expectLater(
        repo.save('subjects', {'name': '   ', 'color': 0}),
        throwsArgumentError,
      );
      final subject = await repo.save('subjects', {
        'name': 'История',
        'color': 2,
      });
      await expectLater(
        repo.save('lessons', {
          'subject_id': subject,
          'weekday': 2,
          'start_minute': 700,
          'end_minute': 600,
        }),
        throwsArgumentError,
      );
      expect((await repo.readAll()).lessons, isEmpty);
    },
  );
}
