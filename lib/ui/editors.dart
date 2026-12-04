// Compatibility with Flutter versions before the Material package extraction.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../app/planner_controller.dart';
import '../data/planner_repository.dart';
import '../domain/planner_logic.dart';
import 'theme.dart';

Future<void> editRecord(
  BuildContext context,
  PlannerController controller,
  String table, [
  RecordRow? row,
]) async {
  if (table != 'subjects' && controller.data.subjects.isEmpty) {
    final create = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Сначала добавим предмет'),
        content: const Text(
          'Занятия, задания и карточки относятся к предмету.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Позже'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Добавить предмет'),
          ),
        ],
      ),
    );
    if (create != true || !context.mounted) return;
    await editRecord(context, controller, 'subjects');
    if (!context.mounted || controller.data.subjects.isEmpty) return;
  }
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) =>
        RecordEditor(controller: controller, table: table, row: row),
  );
}

Future<void> deleteRecord(
  BuildContext context,
  PlannerController controller,
  String table,
  RecordRow row,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(table == 'subjects' ? 'Удалить предмет?' : 'Удалить запись?'),
      content: Text(
        table == 'subjects'
            ? 'Удалятся все задания, занятия, карточки и история повторений этого предмета.'
            : 'Эту запись нельзя будет восстановить.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Отмена'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text(
            'Удалить',
            style: TextStyle(color: Color(0xFFB65B68)),
          ),
        ),
      ],
    ),
  );
  if (confirmed == true) {
    try {
      await controller.remove(table, number(row, 'id'));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось удалить запись')),
        );
      }
    }
  }
}

class RecordEditor extends StatefulWidget {
  const RecordEditor({
    super.key,
    required this.controller,
    required this.table,
    this.row,
  });
  final PlannerController controller;
  final String table;
  final RecordRow? row;
  @override
  State<RecordEditor> createState() => _RecordEditorState();
}

class _RecordEditorState extends State<RecordEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title,
      _description,
      _answer,
      _location,
      _teacher;
  int? _subject;
  late int _color, _weekday, _start, _end, _priority;
  late DateTime _due;
  int? _reminder;
  late bool _lessonReminder;
  bool _saving = false;
  String? _error;
  String get table => widget.table;
  @override
  void initState() {
    super.initState();
    final row = widget.row ?? <String, Object?>{};
    _title = TextEditingController(
      text: words(
        row,
        table == 'subjects'
            ? 'name'
            : table == 'flashcards'
            ? 'question'
            : 'title',
      ),
    );
    _description = TextEditingController(text: words(row, 'description'));
    _answer = TextEditingController(text: words(row, 'answer'));
    _location = TextEditingController(text: words(row, 'location'));
    _teacher = TextEditingController(text: words(row, 'teacher'));
    _subject =
        row['subject_id'] as int? ??
        (widget.controller.data.subjects.isEmpty
            ? null
            : number(widget.controller.data.subjects.first, 'id'));
    _color = number(row, 'color');
    _weekday = number(row, 'weekday', widget.controller.now().weekday);
    _start = number(row, 'start_minute', 600);
    _end = number(row, 'end_minute', 690);
    _priority = number(row, 'priority', 1);
    _due = row['due_at'] == null
        ? widget.controller.now().add(const Duration(days: 1))
        : moment(row, 'due_at');
    _reminder = row['reminder_minutes'] as int?;
    _lessonReminder = number(row, 'reminder_enabled') == 1;
  }

  @override
  void dispose() {
    for (final c in [_title, _description, _answer, _location, _teacher]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget field(
    TextEditingController controller,
    String label, {
    bool required = false,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      minLines: lines,
      maxLines: lines == 1 ? 1 : 5,
      textCapitalization: TextCapitalization.sentences,
      validator: required
          ? (value) =>
                value == null || value.trim().isEmpty ? 'Заполните поле' : null
          : null,
    ),
  );
  Future<void> pickTime(bool start) async {
    final value = start ? _start : _end;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: value ~/ 60, minute: value % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (time != null && mounted) {
      setState(() {
        if (start) {
          _start = time.hour * 60 + time.minute;
        } else {
          _end = time.hour * 60 + time.minute;
        }
      });
    }
  }

  Future<void> pickDue() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_due),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (time != null && mounted) {
      setState(
        () => _due = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        ),
      );
    }
  }

  Future<void> save() async {
    if (_saving || !_form.currentState!.validate()) return;
    if (table == 'lessons' && _end <= _start) {
      setState(() => _error = 'Окончание должно быть позже начала');
      return;
    }
    if (table == 'lessons') {
      final conflicts = widget.controller.data.lessons.where(
        (r) =>
            r['id'] != widget.row?['id'] &&
            number(r, 'weekday') == _weekday &&
            number(r, 'start_minute') < _end &&
            number(r, 'end_minute') > _start,
      );
      if (conflicts.isNotEmpty) {
        final keep = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Занятия пересекаются'),
            content: const Text(
              'На это время уже есть занятие. Всё равно сохранить?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Изменить время'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Сохранить'),
              ),
            ],
          ),
        );
        if (keep != true || !mounted) return;
      }
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final row = <String, Object?>{
      if (widget.row?['id'] != null) 'id': widget.row!['id'],
    };
    if (table == 'subjects') {
      row.addAll({'name': _title.text, 'color': _color});
    } else {
      row['subject_id'] = _subject;
    }
    if (table == 'tasks') {
      row.addAll({
        'title': _title.text,
        'description': _description.text,
        'due_at': _due.millisecondsSinceEpoch,
        'priority': _priority,
        'reminder_minutes': _reminder,
      });
    }
    if (table == 'lessons') {
      row.addAll({
        'weekday': _weekday,
        'start_minute': _start,
        'end_minute': _end,
        'location': _location.text,
        'teacher': _teacher.text,
        'reminder_enabled': _lessonReminder ? 1 : 0,
      });
    }
    if (table == 'flashcards') {
      row.addAll({'question': _title.text, 'answer': _answer.text});
    }
    try {
      // Persist learning data independently of the Android permission service.
      await widget.controller.save(table, row);
      final original = widget.row ?? <String, Object?>{};
      final optedIn =
          (table == 'tasks' &&
              _reminder != null &&
              original['reminder_minutes'] == null) ||
          (table == 'lessons' &&
              _lessonReminder &&
              original['reminder_enabled'] != 1);
      if (optedIn && !widget.controller.remindersOn) {
        await widget.controller.setReminders(true);
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Не удалось сохранить. Проверьте поля и попробуйте снова.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final noun = switch (table) {
      'subjects' => 'Предмет',
      'tasks' => 'Задание',
      'lessons' => 'Занятие',
      _ => 'Карточка',
    };
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .9,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDFE1E7),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${widget.row?['id'] == null ? 'Новый' : 'Изменить'} ${noun.toLowerCase()}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      tooltip: 'Закрыть',
                      icon: const Icon(Icons.close, size: 22),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                if (table != 'subjects') ...[
                  DropdownButtonFormField<int>(
                    initialValue: _subject,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Предмет'),
                    items: widget.controller.data.subjects
                        .map(
                          (s) => DropdownMenuItem(
                            value: number(s, 'id'),
                            child: Text(
                              words(s, 'name'),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => _subject = v,
                    validator: (v) => v == null ? 'Выберите предмет' : null,
                  ),
                  const SizedBox(height: 14),
                ],
                if (table != 'lessons')
                  field(
                    _title,
                    table == 'subjects'
                        ? 'Название предмета'
                        : table == 'tasks'
                        ? 'Название задания'
                        : 'Вопрос',
                    required: true,
                    lines: table == 'flashcards' ? 2 : 1,
                  ),
                if (table == 'subjects') ...[
                  const Text('Цвет предмета', style: TextStyle(color: muted)),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: List.generate(
                      subjectColors.length,
                      (i) => Semantics(
                        label: 'Цвет ${i + 1}',
                        selected: _color == i,
                        child: InkWell(
                          onTap: () => setState(() => _color = i),
                          borderRadius: BorderRadius.circular(25),
                          child: Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: subjectColor(i),
                              shape: BoxShape.circle,
                              border: _color == i
                                  ? Border.all(color: subjectInk(i), width: 2)
                                  : null,
                            ),
                            child: _color == i
                                ? Icon(
                                    Icons.check,
                                    color: subjectInk(i),
                                    size: 20,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
                if (table == 'tasks') ...[
                  field(_description, 'Описание', lines: 2),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.calendar_today_outlined,
                      size: 22,
                      color: blue,
                    ),
                    title: const Text('Срок выполнения'),
                    subtitle: Text(
                      '${shortDate(_due)}.${_due.year} · ${clock(_due.hour * 60 + _due.minute)}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: pickDue,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<int>(
                    initialValue: _priority,
                    decoration: const InputDecoration(labelText: 'Приоритет'),
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('Низкий')),
                      DropdownMenuItem(value: 1, child: Text('Обычный')),
                      DropdownMenuItem(value: 2, child: Text('Высокий')),
                    ],
                    onChanged: (v) => _priority = v!,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<int>(
                    initialValue: _reminder ?? -1,
                    decoration: const InputDecoration(labelText: 'Напоминание'),
                    items: const [
                      DropdownMenuItem(
                        value: -1,
                        child: Text('Без напоминания'),
                      ),
                      DropdownMenuItem(value: 10, child: Text('За 10 минут')),
                      DropdownMenuItem(value: 60, child: Text('За 1 час')),
                      DropdownMenuItem(value: 1440, child: Text('За 1 день')),
                    ],
                    onChanged: (v) => _reminder = v == -1 ? null : v,
                  ),
                  const SizedBox(height: 20),
                ],
                if (table == 'lessons') ...[
                  DropdownButtonFormField<int>(
                    initialValue: _weekday,
                    decoration: const InputDecoration(labelText: 'День недели'),
                    items: List.generate(
                      7,
                      (i) => DropdownMenuItem(
                        value: i + 1,
                        child: Text(weekdays[i]),
                      ),
                    ),
                    onChanged: (v) => _weekday = v!,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => pickTime(true),
                          child: Text('С ${clock(_start)}'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => pickTime(false),
                          child: Text('До ${clock(_end)}'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  field(_location, 'Аудитория или место'),
                  field(_teacher, 'Преподаватель'),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Напомнить за 10 минут'),
                    subtitle: const Text('Каждую неделю'),
                    value: _lessonReminder,
                    onChanged: (v) => setState(() => _lessonReminder = v),
                  ),
                  const SizedBox(height: 12),
                ],
                if (table == 'flashcards')
                  field(_answer, 'Ответ', required: true, lines: 3),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                FilledButton(
                  onPressed: _saving ? null : save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Сохранить'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
