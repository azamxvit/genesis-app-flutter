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

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key, required this.controller});
  final PlannerController controller;
  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  late DateTime selected;
  bool _compact = false;
  @override
  void initState() {
    super.initState();
    selected = dayOnly(widget.controller.now());
  }

  void moveWeek(int delta) {
    setState(
      () => selected = DateTime(
        selected.year,
        selected.month,
        selected.day + delta * 7,
      ),
    );
  }

  Future<void> pickDate() async {
    final result = await showDatePicker(
      context: context,
      initialDate: selected,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (result != null && mounted) setState(() => selected = result);
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.controller.data;
    final lessons = data.lessons
        .where((l) => number(l, 'weekday') == selected.weekday)
        .toList();
    final monday = DateTime(
      selected.year,
      selected.month,
      selected.day - selected.weekday + 1,
    );
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 16, 18),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Расписание',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Выбрать дату',
                  onPressed: pickDate,
                  icon: const Icon(
                    CupertinoIcons.calendar,
                    color: muted,
                    size: 24,
                  ),
                ),
                Container(width: 1, height: 22, color: const Color(0xFFE5E5E9)),
                IconButton(
                  tooltip: _compact ? 'Подробный вид' : 'Компактный вид',
                  onPressed: () => setState(() => _compact = !_compact),
                  icon: Icon(
                    _compact
                        ? CupertinoIcons.square_grid_2x2
                        : CupertinoIcons.line_horizontal_3,
                    size: 24,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 15),
            decoration: const BoxDecoration(
              color: Color(0xFFF7F7F8),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Предыдущая неделя',
                      onPressed: () => moveWeek(-1),
                      icon: const Icon(CupertinoIcons.arrow_left, size: 21),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          '${monthNames[selected.month - 1]} ${selected.year}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Следующая неделя',
                      onPressed: () => moveWeek(1),
                      icon: const Icon(CupertinoIcons.arrow_right, size: 21),
                    ),
                  ],
                ),
                Row(
                  children: List.generate(7, (i) {
                    final date = DateTime(
                      monday.year,
                      monday.month,
                      monday.day + i,
                    );
                    final active = date == selected;
                    return Expanded(
                      child: InkWell(
                        onTap: () => setState(() => selected = date),
                        borderRadius: BorderRadius.circular(18),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            children: [
                              Text(
                                shortWeekdays[i],
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: muted,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Container(
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: active ? ink : Colors.transparent,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${date.day}',
                                  style: TextStyle(
                                    color: active ? Colors.white : ink,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          Expanded(
            child: lessons.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      EmptyView(
                        title: 'Свободный день',
                        message:
                            'Добавь занятия на ${weekdays[selected.weekday - 1].toLowerCase()}. Они будут повторяться каждую неделю.',
                        icon: CupertinoIcons.calendar,
                        action: OutlinedButton(
                          onPressed: () => editRecord(
                            context,
                            widget.controller,
                            'lessons',
                            {'weekday': selected.weekday},
                          ),
                          child: const Text('Добавить занятие'),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(24, 26, 24, 90),
                    itemCount: lessons.length,
                    itemBuilder: (context, i) => LessonTimelineTile(
                      lesson: lessons[i],
                      subject: data.subject(lessons[i]['subject_id']),
                      compact: _compact,
                      last: i == lessons.length - 1,
                      onTap: () => editRecord(
                        context,
                        widget.controller,
                        'lessons',
                        lessons[i],
                      ),
                      onDelete: () => deleteRecord(
                        context,
                        widget.controller,
                        'lessons',
                        lessons[i],
                      ),
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.small(
        tooltip: 'Добавить',
        backgroundColor: const Color(0xFFE6ECFA),
        foregroundColor: blue,
        elevation: 0,
        onPressed: widget.controller.busy
            ? null
            : () => editRecord(context, widget.controller, 'lessons', {
                'weekday': selected.weekday,
              }),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class LessonTimelineTile extends StatelessWidget {
  const LessonTimelineTile({
    super.key,
    required this.lesson,
    required this.subject,
    required this.onTap,
    required this.onDelete,
    this.compact = false,
    this.last = false,
  });
  final RecordRow lesson, subject;
  final VoidCallback onTap, onDelete;
  final bool compact, last;
  @override
  Widget build(BuildContext context) {
    final color = number(subject, 'color');
    return Stack(
      children: [
        if (!last)
          Positioned(
            left: 7,
            top: 14,
            bottom: 0,
            child: Container(width: 1, color: const Color(0xFFD8DAE3)),
          ),
        Positioned(
          left: 1,
          top: 5,
          child: Container(
            width: 13,
            height: 13,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: subjectColor(color),
            ),
            child: Center(
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: subjectInk(color),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 28, bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${clock(number(lesson, 'start_minute'))} – ${clock(number(lesson, 'end_minute'))}',
                style: const TextStyle(fontSize: 14, color: Color(0xFF636773)),
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: onTap,
                onLongPress: onDelete,
                borderRadius: BorderRadius.circular(9),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(
                    color: subjectColor(color),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        words(subject, 'name'),
                        style: const TextStyle(fontSize: 16, height: 1.25),
                      ),
                      if (words(lesson, 'location').isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          words(lesson, 'location'),
                          style: TextStyle(
                            fontSize: 12,
                            color: subjectInk(color),
                          ),
                        ),
                      ],
                      if (!compact && words(lesson, 'teacher').isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            words(lesson, 'teacher'),
                            style: TextStyle(
                              fontSize: 11,
                              color: subjectInk(color),
                            ),
                          ),
                        ),
                      ],
                      if (number(lesson, 'reminder_enabled') == 1) ...[
                        const SizedBox(height: 8),
                        Icon(
                          CupertinoIcons.bell,
                          size: 12,
                          color: subjectInk(color),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
