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

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.onTasks,
    required this.onCards,
    required this.onTimetable,
    required this.onProfile,
  });
  final PlannerController controller;
  final VoidCallback onTasks, onCards, onTimetable, onProfile;
  @override
  Widget build(BuildContext context) {
    final data = controller.data, now = controller.now();
    final today = data.lessons
        .where((r) => number(r, 'weekday') == now.weekday)
        .toList();
    final minute = now.hour * 60 + now.minute;
    final upcoming = today
        .where((r) => number(r, 'end_minute') > minute)
        .toList();
    final hero = upcoming.isNotEmpty
        ? upcoming.first
        : today.isNotEmpty
        ? today.first
        : null;
    final tasks = data.tasks.where((r) => r['completed_at'] == null).toList();
    final due = data.dueCards(now).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Привет, ${controller.name}!',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            Stack(
              children: [
                IconButton(
                  tooltip: 'Напоминания',
                  onPressed: onProfile,
                  icon: const Icon(CupertinoIcons.bell, size: 25),
                ),
                if (controller.remindersOn)
                  Positioned(
                    right: 13,
                    top: 11,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF1A461),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 34),
        Row(
          children: [
            const Expanded(
              child: Text('Твои занятия', style: TextStyle(fontSize: 15)),
            ),
            Text(
              '${today.length} на сегодня',
              style: const TextStyle(fontSize: 12, color: muted),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (hero != null)
          _CurrentLesson(
            lesson: hero,
            subject: data.subject(hero['subject_id']),
            now: now,
            onTap: onTimetable,
          )
        else
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE5EAFB), Color(0xFFC5D4F0)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Место для новых знаний',
                        style: TextStyle(
                          fontSize: 20,
                          color: Color(0xFF314877),
                        ),
                      ),
                    ),
                    GraphIllustration(),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  data.subjects.isEmpty
                      ? 'Добавь предмет и первое занятие'
                      : 'На сегодня занятий нет',
                  style: const TextStyle(color: blue),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonal(
                    onPressed: () => editRecord(context, controller, 'lessons'),
                    child: const Text('Добавить занятие'),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 30),
        Row(
          children: [
            const Expanded(
              child: Text('Задания', style: TextStyle(fontSize: 16)),
            ),
            TextButton(
              onPressed: onTasks,
              child: const Text(
                'Все',
                style: TextStyle(fontSize: 12, color: muted),
              ),
            ),
          ],
        ),
        if (tasks.any((t) => moment(t, 'due_at').isBefore(now)))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              '${tasks.where((t) => moment(t, 'due_at').isBefore(now)).length} просрочено',
              style: const TextStyle(fontSize: 12, color: Color(0xFFA65060)),
            ),
          ),
        const SizedBox(height: 6),
        if (tasks.isEmpty)
          EmptyView(
            title: 'Всё под контролем',
            message: 'Здесь появятся задания с ближайшими сроками.',
            icon: CupertinoIcons.square_pencil,
            action: OutlinedButton(
              onPressed: () => editRecord(context, controller, 'tasks'),
              child: const Text('Добавить задание'),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) => Wrap(
              spacing: 12,
              runSpacing: 12,
              children: tasks
                  .take(4)
                  .map(
                    (task) => SizedBox(
                      width: (constraints.maxWidth - 12) / 2,
                      child: TaskCard(
                        task: task,
                        subject: data.subject(task['subject_id']),
                        now: now,
                        onTap: () =>
                            editRecord(context, controller, 'tasks', task),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        const SizedBox(height: 26),
        InkWell(
          onTap: onCards,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F6FA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  CupertinoIcons.rectangle_stack,
                  color: blue,
                  size: 23,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Повторение материала',
                        style: TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        due == 0
                            ? 'Карточки ждут новых вопросов'
                            : 'Карточек к повторению: $due',
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: muted),
              ],
            ),
          ),
        ),
        if (data.subjects.isEmpty) ...[
          const SizedBox(height: 20),
          TextButton(
            onPressed: controller.busy
                ? null
                : () async {
                    try {
                      await controller.loadExamples();
                    } catch (_) {}
                  },
            child: const Text(
              'Посмотреть на учебном примере',
              style: TextStyle(fontSize: 12, color: muted),
            ),
          ),
        ],
      ],
    );
  }
}

class _CurrentLesson extends StatelessWidget {
  const _CurrentLesson({
    required this.lesson,
    required this.subject,
    required this.now,
    required this.onTap,
  });
  final RecordRow lesson, subject;
  final DateTime now;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final minute = now.hour * 60 + now.minute;
    final status =
        minute >= number(lesson, 'start_minute') &&
            minute < number(lesson, 'end_minute')
        ? 'Сейчас'
        : minute < number(lesson, 'start_minute')
        ? 'Далее'
        : 'Сегодня';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          colors: [Color(0xFFE3E8FC), Color(0xFFBDCCEA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(status, style: const TextStyle(color: blue, fontSize: 14)),
              const SizedBox(width: 18),
              Flexible(
                child: Text(
                  '${clock(number(lesson, 'start_minute'))} – ${clock(number(lesson, 'end_minute'))}',
                  style: const TextStyle(color: blue, fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  words(subject, 'name'),
                  style: const TextStyle(
                    fontSize: 23,
                    color: Color(0xFF213D73),
                    height: 1.2,
                    letterSpacing: -.5,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const GraphIllustration(),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: onTap,
              style: TextButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF243D70),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(7),
                ),
                minimumSize: const Size(0, 46),
              ),
              icon: const Icon(CupertinoIcons.calendar, size: 21),
              label: const Text(
                'Открыть занятие',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.subject,
    required this.now,
    required this.onTap,
  });
  final RecordRow task, subject;
  final DateTime now;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final n = number(subject, 'color'), due = moment(task, 'due_at');
    final days = dayOnly(due).difference(dayOnly(now)).inDays;
    final overdue = task['completed_at'] == null && due.isBefore(now);
    final label = overdue
        ? 'Просрочено'
        : days == 0
        ? 'Сегодня до ${clock(due.hour * 60 + due.minute)}'
        : days == 1
        ? 'Завтра, ${clock(due.hour * 60 + due.minute)}'
        : 'До ${shortDate(due)}';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 192),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: subjectColor(n),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              words(subject, 'name'),
              style: TextStyle(
                fontSize: 12,
                color: subjectInk(n),
                height: 1.25,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Text(
              words(task, 'title'),
              style: const TextStyle(fontSize: 15, height: 1.3),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Icon(
                  CupertinoIcons.clock,
                  size: 12,
                  color: overdue ? const Color(0xFFA65060) : subjectInk(n),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      color: overdue ? const Color(0xFFA65060) : subjectInk(n),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
