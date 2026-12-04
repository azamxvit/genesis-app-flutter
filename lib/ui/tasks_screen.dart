// Compatibility with Flutter versions before the Cupertino package extraction.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
// Compatibility with Flutter versions before the Material package extraction.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../app/planner_controller.dart';
import '../data/planner_repository.dart';
import '../domain/planner_logic.dart';
import 'editors.dart';
import 'theme.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({
    super.key,
    required this.controller,
    required this.onCardsChanged,
    this.initialCards = false,
  });
  final PlannerController controller;
  final ValueChanged<bool> onCardsChanged;
  final bool initialCards;
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  bool cards = false;
  int filter = 0;
  int? subject;
  @override
  void initState() {
    super.initState();
    cards = widget.initialCards;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller, d = c.data;
    if (subject != null && !d.subjects.any((s) => s['id'] == subject)) {
      subject = null;
    }
    final tasks = d.tasks
        .where(
          (t) =>
              (subject == null || t['subject_id'] == subject) &&
              (filter == 0 ||
                  filter == 1 && t['completed_at'] == null ||
                  filter == 2 && t['completed_at'] != null),
        )
        .toList();
    final flashcards = d.flashcards
        .where((t) => subject == null || t['subject_id'] == subject)
        .toList();
    final due = d.dueCards(c.now(), subjectId: subject);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 25, 24, 100),
      children: [
        Text('Твоя учёба', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 24),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: false,
              label: Text('Задания'),
              icon: Icon(CupertinoIcons.square_pencil, size: 18),
            ),
            ButtonSegment(
              value: true,
              label: Text('Карточки'),
              icon: Icon(CupertinoIcons.rectangle_stack, size: 18),
            ),
          ],
          selected: {cards},
          onSelectionChanged: (s) => setState(() {
            cards = s.first;
            widget.onCardsChanged(cards);
          }),
        ),
        const SizedBox(height: 20),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Все предметы'),
                selected: subject == null,
                onSelected: (_) => setState(() => subject = null),
              ),
              for (final s in d.subjects) ...[
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(words(s, 'name')),
                  selected: subject == s['id'],
                  onSelected: (_) => setState(() => subject = number(s, 'id')),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (!cards) ...[
          Wrap(
            spacing: 16,
            children: List.generate(
              3,
              (i) => TextButton(
                onPressed: () => setState(() => filter = i),
                style: TextButton.styleFrom(
                  foregroundColor: filter == i ? ink : muted,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(40, 40),
                ),
                child: Text(
                  ['Все', 'Активные', 'Выполненные'][i],
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: filter == i ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (tasks.isEmpty)
            EmptyView(
              title: filter == 2
                  ? 'Пока нет выполненных заданий'
                  : 'Здесь появятся твои задания',
              message: 'Большие цели начинаются с небольших шагов.',
              icon: CupertinoIcons.check_mark_circled,
              action: OutlinedButton(
                onPressed: () => editRecord(context, c, 'tasks'),
                child: const Text('Добавить задание'),
              ),
            ),
          for (final task in tasks)
            _TaskRow(
              task: task,
              subject: d.subject(task['subject_id']),
              controller: c,
            ),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFE8ECFA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${due.length} к повторению',
                  style: const TextStyle(
                    fontSize: 23,
                    color: Color(0xFF3B5181),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Вспоминай по чуть-чуть каждый день',
                  style: TextStyle(fontSize: 12, color: blue),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: due.isEmpty
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => ReviewScreen(
                                controller: c,
                                queue: List.of(due),
                              ),
                            ),
                          ),
                    child: const Text('Начать повторение'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (flashcards.isEmpty)
            EmptyView(
              title: 'Собери свою колоду',
              message:
                  'Запиши вопрос и ответ — приложение подберёт время следующего повторения.',
              action: OutlinedButton(
                onPressed: () => editRecord(context, c, 'flashcards'),
                child: const Text('Добавить карточку'),
              ),
            ),
          for (final card in flashcards)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                tileColor: subjectColor(
                  number(d.subject(card['subject_id']), 'color'),
                ).withValues(alpha: .65),
                title: Text(
                  words(card, 'question'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${words(d.subject(card['subject_id']), 'name')} · ${number(card, 'next_review_at') <= c.now().millisecondsSinceEpoch ? 'Пора повторить' : shortDate(moment(card, 'next_review_at'))}',
                  style: const TextStyle(fontSize: 11, color: muted),
                ),
                onTap: () => editRecord(context, c, 'flashcards', card),
                trailing: PopupMenuButton<String>(
                  tooltip: 'Действия с карточкой',
                  onSelected: (_) =>
                      deleteRecord(context, c, 'flashcards', card),
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Удалить'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.task,
    required this.subject,
    required this.controller,
  });
  final RecordRow task, subject;
  final PlannerController controller;
  @override
  Widget build(BuildContext context) {
    final done = task['completed_at'] != null;
    final due = moment(task, 'due_at');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: subjectColor(number(subject, 'color')).withValues(alpha: .7),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () => editRecord(context, controller, 'tasks', task),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 12, 4, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  tooltip: done ? 'Вернуть в активные' : 'Выполнить задание',
                  onPressed: controller.busy
                      ? null
                      : () async {
                          try {
                            await controller.toggleTask(task);
                          } catch (_) {}
                        },
                  icon: Icon(
                    done
                        ? CupertinoIcons.check_mark_circled_solid
                        : CupertinoIcons.circle,
                    size: 24,
                    color: done ? subjectInk(number(subject, 'color')) : muted,
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          words(subject, 'name'),
                          style: TextStyle(
                            fontSize: 11,
                            color: subjectInk(number(subject, 'color')),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          words(task, 'title'),
                          style: TextStyle(
                            fontSize: 15,
                            decoration: done
                                ? TextDecoration.lineThrough
                                : null,
                            color: done ? muted : ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              '${shortDate(due)} · ${clock(due.hour * 60 + due.minute)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: !done && due.isBefore(controller.now())
                                    ? const Color(0xFFA65060)
                                    : muted,
                              ),
                            ),
                            if (number(task, 'priority') == 2)
                              const Text(
                                'Высокий приоритет',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFFA65060),
                                ),
                              ),
                            if (task['reminder_minutes'] != null)
                              const Icon(
                                CupertinoIcons.bell,
                                size: 12,
                                color: muted,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Действия с заданием',
                  icon: const Icon(Icons.more_vert, size: 20, color: muted),
                  onSelected: (_) =>
                      deleteRecord(context, controller, 'tasks', task),
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Удалить'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({
    super.key,
    required this.controller,
    required this.queue,
  });
  final PlannerController controller;
  final List<RecordRow> queue;
  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  int index = 0, remembered = 0;
  bool revealed = false, saving = false;
  String? error;
  Future<void> grade(bool remember) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await widget.controller.reviewCard(
        number(widget.queue[index], 'id'),
        remember,
      );
      if (mounted) {
        setState(() {
          if (remember) remembered++;
          index++;
          revealed = false;
          saving = false;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error = 'Ответ не сохранился. Попробуйте ещё раз.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final finished = index >= widget.queue.length;
    final card = finished ? null : widget.queue[index];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Повторение', style: TextStyle(fontSize: 19)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: finished
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        CupertinoIcons.check_mark_circled,
                        size: 66,
                        color: blue,
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Повторение завершено',
                        style: TextStyle(fontSize: 23),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Помнишь $remembered из ${widget.queue.length}.\nСледующее повторение уже запланировано.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: muted, height: 1.6),
                      ),
                      const SizedBox(height: 28),
                      FilledButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Отлично'),
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            words(
                              widget.controller.data.subject(
                                card!['subject_id'],
                              ),
                              'name',
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: muted, fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${index + 1} / ${widget.queue.length}',
                          style: const TextStyle(color: blue, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: index / widget.queue.length,
                      color: blue,
                      backgroundColor: const Color(0xFFEEEFF5),
                      borderRadius: BorderRadius.circular(5),
                      minHeight: 5,
                    ),
                    const SizedBox(height: 28),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: revealed
                              ? const Color(0xFFDFF0E4)
                              : const Color(0xFFE3E8F9),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              Text(
                                revealed ? 'ОТВЕТ' : 'ВОПРОС',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: blue,
                                  letterSpacing: 2,
                                ),
                              ),
                              const SizedBox(height: 35),
                              Text(
                                words(card, revealed ? 'answer' : 'question'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 25,
                                  height: 1.45,
                                  color: Color(0xFF293C64),
                                ),
                              ),
                              const SizedBox(height: 35),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    if (!revealed)
                      FilledButton(
                        onPressed: () => setState(() => revealed = true),
                        child: const Text('Показать ответ'),
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving ? null : () => grade(false),
                              child: const Text('Не помню'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: saving ? null : () => grade(true),
                              child: saving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Помню'),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 12),
                    const Text(
                      'Оценивай честно — так повторение будет полезнее',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: muted),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
