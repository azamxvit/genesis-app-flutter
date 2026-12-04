import 'package:path/path.dart' as paths;
import 'package:sqflite/sqflite.dart';
import '../domain/planner_logic.dart';

typedef RecordRow = Map<String, Object?>;
int number(RecordRow row, String key, [int fallback = 0]) =>
    (row[key] as num?)?.toInt() ?? fallback;
String words(RecordRow row, String key, [String fallback = '']) =>
    row[key]?.toString() ?? fallback;
DateTime moment(RecordRow row, String key) =>
    DateTime.fromMillisecondsSinceEpoch(number(row, key));

class PlannerData {
  const PlannerData({
    this.subjects = const [],
    this.tasks = const [],
    this.lessons = const [],
    this.flashcards = const [],
    this.history = const [],
    this.settings = const {},
  });
  final List<RecordRow> subjects, tasks, lessons, flashcards, history;
  final Map<String, String> settings;
  RecordRow subject(Object? id) => subjects.firstWhere(
    (s) => s['id'] == id,
    orElse: () => {'name': 'Предмет', 'color': 0},
  );
  List<RecordRow> dueCards(DateTime now, {int? subjectId}) => flashcards
      .where(
        (c) =>
            number(c, 'next_review_at') <= now.millisecondsSinceEpoch &&
            (subjectId == null || c['subject_id'] == subjectId),
      )
      .toList();
}

class PlannerRepository {
  PlannerRepository._(this._db);
  final Database _db;
  static const _tables = {'subjects', 'tasks', 'lessons', 'flashcards'};

  static Future<PlannerRepository> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final selected = factory ?? databaseFactory;
    final location =
        path ?? paths.join(await selected.getDatabasesPath(), 'timetable.db');
    final db = await selected.openDatabase(
      location,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          for (final sql in [
            'CREATE TABLE subjects (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL CHECK(length(trim(name)) > 0), color INTEGER NOT NULL DEFAULT 0)',
            'CREATE TABLE tasks (id INTEGER PRIMARY KEY AUTOINCREMENT, subject_id INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE, title TEXT NOT NULL CHECK(length(trim(title)) > 0), description TEXT NOT NULL DEFAULT \'\', due_at INTEGER NOT NULL, priority INTEGER NOT NULL DEFAULT 1 CHECK(priority BETWEEN 0 AND 2), completed_at INTEGER, reminder_minutes INTEGER, created_at INTEGER NOT NULL)',
            'CREATE TABLE lessons (id INTEGER PRIMARY KEY AUTOINCREMENT, subject_id INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE, weekday INTEGER NOT NULL CHECK(weekday BETWEEN 1 AND 7), start_minute INTEGER NOT NULL CHECK(start_minute BETWEEN 0 AND 1439), end_minute INTEGER NOT NULL CHECK(end_minute > start_minute AND end_minute <= 1439), location TEXT NOT NULL DEFAULT \'\', teacher TEXT NOT NULL DEFAULT \'\', reminder_enabled INTEGER NOT NULL DEFAULT 0)',
            'CREATE TABLE flashcards (id INTEGER PRIMARY KEY AUTOINCREMENT, subject_id INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE, question TEXT NOT NULL CHECK(length(trim(question)) > 0), answer TEXT NOT NULL CHECK(length(trim(answer)) > 0), interval_days INTEGER NOT NULL DEFAULT 0, next_review_at INTEGER NOT NULL, created_at INTEGER NOT NULL)',
            'CREATE TABLE review_history (id INTEGER PRIMARY KEY AUTOINCREMENT, flashcard_id INTEGER NOT NULL REFERENCES flashcards(id) ON DELETE CASCADE, reviewed_at INTEGER NOT NULL, remembered INTEGER NOT NULL CHECK(remembered IN (0,1)))',
            'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
            'CREATE INDEX task_due ON tasks(due_at)',
            'CREATE INDEX task_subject ON tasks(subject_id)',
            'CREATE INDEX lesson_day ON lessons(weekday, start_minute)',
            'CREATE INDEX lesson_subject ON lessons(subject_id)',
            'CREATE INDEX card_due ON flashcards(next_review_at)',
            'CREATE INDEX card_subject ON flashcards(subject_id)',
            'CREATE INDEX history_time ON review_history(reviewed_at)',
            'CREATE INDEX history_card ON review_history(flashcard_id)',
          ]) {
            await db.execute(sql);
          }
        },
      ),
    );
    return PlannerRepository._(db);
  }

  Future<PlannerData> readAll() => _db.transaction(
    (tx) async => PlannerData(
      subjects: await tx.query('subjects', orderBy: 'id'),
      tasks: await tx.query('tasks', orderBy: 'due_at, id'),
      lessons: await tx.query('lessons', orderBy: 'weekday, start_minute'),
      flashcards: await tx.query('flashcards', orderBy: 'next_review_at, id'),
      history: await tx.query('review_history', orderBy: 'reviewed_at'),
      settings: {
        for (final r in await tx.query('settings'))
          r['key'] as String: r['value'] as String,
      },
    ),
  );

  Future<int> save(String table, RecordRow input) async {
    if (!_tables.contains(table)) throw ArgumentError('Неизвестная таблица');
    return _db.transaction((tx) async {
      final id = input['id'];
      final existing = id == null
          ? <RecordRow>[]
          : await tx.query(table, where: 'id = ?', whereArgs: [id]);
      if (id != null && existing.isEmpty) {
        throw StateError('Запись уже удалена');
      }
      final row = <String, Object?>{
        if (existing.isNotEmpty) ...existing.single,
        ...input,
      };
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final key in [
        'name',
        'title',
        'question',
        'answer',
        'description',
        'location',
        'teacher',
      ]) {
        if (row[key] is String) row[key] = (row[key] as String).trim();
      }
      final requiredKeys = switch (table) {
        'subjects' => ['name'],
        'tasks' => ['title'],
        'flashcards' => ['question', 'answer'],
        _ => <String>[],
      };
      if (requiredKeys.any((key) => words(row, key).isEmpty)) {
        throw ArgumentError('Заполните обязательные поля');
      }
      if (table == 'lessons' &&
          (number(row, 'end_minute') <= number(row, 'start_minute'))) {
        throw ArgumentError('Окончание должно быть позже начала');
      }
      if (id == null) {
        if (table == 'tasks' || table == 'flashcards') {
          row.putIfAbsent('created_at', () => now);
        }
        if (table == 'flashcards') row.putIfAbsent('next_review_at', () => now);
        return tx.insert(table, row);
      }
      row.remove('id');
      await tx.update(table, row, where: 'id = ?', whereArgs: [id]);
      return id as int;
    });
  }

  Future<void> remove(String table, int id) async {
    if (!_tables.contains(table)) throw ArgumentError('Неизвестная таблица');
    await _db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> review(int id, bool remembered, DateTime now) =>
      _db.transaction((tx) async {
        final rows = await tx.query(
          'flashcards',
          where: 'id = ?',
          whereArgs: [id],
        );
        if (rows.isEmpty) throw StateError('Карточка уже удалена');
        final schedule = nextReview(
          number(rows.single, 'interval_days'),
          remembered,
          now,
        );
        await tx.update(
          'flashcards',
          {
            'interval_days': schedule.interval,
            'next_review_at': schedule.due.millisecondsSinceEpoch,
          },
          where: 'id = ?',
          whereArgs: [id],
        );
        await tx.insert('review_history', {
          'flashcard_id': id,
          'remembered': remembered ? 1 : 0,
          'reviewed_at': now.millisecondsSinceEpoch,
        });
      });

  Future<void> setSetting(String key, String value) async {
    await _db.insert('settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> addExamples(DateTime now) => _db.transaction((tx) async {
    if ((await tx.query('subjects', limit: 1)).isNotEmpty) return;
    final subjects = <int>[];
    for (final (i, name) in [
      'Математический анализ',
      'Исследование операций',
      'Компьютерные сети',
      'Программирование',
    ].indexed) {
      subjects.add(await tx.insert('subjects', {'name': name, 'color': i}));
    }
    for (final (i, range) in [(520, 615), (655, 730), (740, 835)].indexed) {
      await tx.insert('lessons', {
        'subject_id': subjects[i],
        'weekday': now.weekday,
        'start_minute': range.$1,
        'end_minute': range.$2,
        'teacher': ['Иванов И. В.', 'Петрова М. С.', 'Смирнов А. Н.'][i],
        'location': 'Аудитория ${204 + i}',
        'reminder_enabled': 0,
      });
    }
    for (final (i, title) in [
      'Лабораторная работа №1',
      'Проект: обработка изображений',
      'Архитектура вычислительных систем',
      'Подготовиться к семинару',
    ].indexed) {
      await tx.insert('tasks', {
        'subject_id': subjects[(i + 2) % 4],
        'title': title,
        'due_at': DateTime(
          now.year,
          now.month,
          now.day + i + 1,
          18,
        ).millisecondsSinceEpoch,
        'priority': i == 0 ? 2 : 1,
        'created_at': now.millisecondsSinceEpoch,
      });
    }
    for (final (question, answer) in [
      (
        'Что такое производная?',
        'Предел отношения приращения функции к приращению аргумента.',
      ),
      ('Что такое IP-адрес?', 'Числовой адрес устройства в компьютерной сети.'),
      (
        'Что такое транзакция?',
        'Атомарная последовательность операций с базой данных.',
      ),
    ]) {
      await tx.insert('flashcards', {
        'subject_id': subjects[0],
        'question': question,
        'answer': answer,
        'created_at': now.millisecondsSinceEpoch,
        'next_review_at': now.millisecondsSinceEpoch,
      });
    }
  });

  Future<void> close() => _db.close();
}
