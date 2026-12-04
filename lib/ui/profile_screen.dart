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

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.controller});
  final PlannerController controller;
  Future<void> rename(BuildContext context) async {
    var name = controller.name == 'студент' ? '' : controller.name;
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Как тебя зовут?'),
        content: TextFormField(
          initialValue: name,
          onChanged: (value) => name = value,
          autofocus: true,
          maxLength: 30,
          decoration: const InputDecoration(labelText: 'Имя'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, name),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    if (result != null) {
      try {
        await controller.setName(result);
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = controller.data, now = controller.now();
    final activity = activitySummary([
      ...d.history.map((r) => moment(r, 'reviewed_at')),
      ...d.tasks
          .where((r) => r['completed_at'] != null)
          .map((r) => moment(r, 'completed_at')),
    ], now);
    final since = DateTime(now.year, now.month, now.day - 6);
    final reviews = d.history
        .where(
          (r) =>
              !moment(r, 'reviewed_at').isBefore(since) &&
              !moment(r, 'reviewed_at').isAfter(now),
        )
        .toList();
    final correct = reviews.where((r) => number(r, 'remembered') == 1).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 25, 24, 30),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Твой профиль',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            IconButton(
              tooltip: 'Изменить имя',
              onPressed: () => rename(context),
              icon: const Icon(CupertinoIcons.pencil, size: 22, color: muted),
            ),
          ],
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: const Color(0xFFE6EBF9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(CupertinoIcons.person, color: blue, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    controller.name == 'студент'
                        ? 'Моё учебное пространство'
                        : controller.name,
                    style: const TextStyle(fontSize: 17),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Каждый день — немного вперёд',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),
        const Text('Предметы', style: TextStyle(fontSize: 17)),
        const SizedBox(height: 12),
        for (final s in d.subjects)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              contentPadding: const EdgeInsets.only(left: 12, right: 0),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              tileColor: subjectColor(
                number(s, 'color'),
              ).withValues(alpha: .65),
              leading: Icon(
                CupertinoIcons.book,
                size: 23,
                color: subjectInk(number(s, 'color')),
              ),
              title: Text(
                words(s, 'name'),
                style: const TextStyle(fontSize: 14),
              ),
              subtitle: Text(
                '${d.tasks.where((t) => t['subject_id'] == s['id'] && t['completed_at'] == null).length} активных заданий',
                style: const TextStyle(fontSize: 11, color: muted),
              ),
              onTap: () => editRecord(context, controller, 'subjects', s),
              trailing: PopupMenuButton<String>(
                tooltip: 'Действия с предметом',
                onSelected: (_) =>
                    deleteRecord(context, controller, 'subjects', s),
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'delete', child: Text('Удалить')),
                ],
              ),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => editRecord(context, controller, 'subjects'),
            icon: const Icon(Icons.add, size: 19),
            label: const Text('Добавить предмет'),
          ),
        ),
        const SizedBox(height: 24),
        const Text('Твой прогресс', style: TextStyle(fontSize: 17)),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _Metric(
                value:
                    '${d.tasks.where((t) => t['completed_at'] != null).length}',
                label: 'Заданий готово',
                color: subjectColors[0],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Metric(
                value: '${activity.streak}',
                label: 'Дней подряд',
                color: subjectColors[2],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F8FA),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Активность за неделю',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 90,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (i) {
                    final max = activity.daily.fold<int>(
                      1,
                      (a, b) => a > b ? a : b,
                    );
                    return Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '${activity.daily[i]}',
                            style: const TextStyle(fontSize: 10, color: muted),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            width: 20,
                            height: activity.daily[i] == 0
                                ? 3
                                : activity.daily[i] / max * 50,
                            decoration: BoxDecoration(
                              color: i == 6 ? blue : const Color(0xFFCDD8F3),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 9),
                          Text(
                            shortWeekdays[DateTime(
                                  now.year,
                                  now.month,
                                  now.day - 6 + i,
                                ).weekday -
                                1],
                            style: const TextStyle(fontSize: 10, color: muted),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Повторений: ${reviews.length} · Помню: ${reviews.isEmpty ? '—' : '${(correct / reviews.length * 100).round()}%'}',
                style: const TextStyle(fontSize: 12, color: blue),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        const Text('Напоминания', style: TextStyle(fontSize: 17)),
        const SizedBox(height: 6),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Уведомления об учёбе',
            style: TextStyle(fontSize: 14),
          ),
          subtitle: Text(
            controller.notificationsAllowed
                ? 'Разрешены на устройстве'
                : 'Разрешение на устройстве не выдано',
            style: const TextStyle(fontSize: 11, color: muted),
          ),
          value: controller.remindersOn,
          onChanged: controller.busy
              ? null
              : (v) async {
                  try {
                    await controller.setReminders(v);
                  } catch (_) {}
                },
        ),
        if (controller.remindersOn && !controller.notificationsAllowed)
          TextButton(
            onPressed: controller.busy
                ? null
                : () async {
                    try {
                      await controller.setReminders(true);
                    } catch (_) {}
                  },
            child: const Text('Запросить разрешение'),
          ),
        const Text(
          'Планируются 64 ближайших напоминания. При открытии приложения список обновляется. Время доставки зависит от настроек Android и энергосбережения.',
          style: TextStyle(fontSize: 11, color: muted, height: 1.5),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: controller.busy ? null : controller.load,
            icon: const Icon(CupertinoIcons.arrow_clockwise, size: 15),
            label: const Text(
              'Обновить напоминания',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ),
        const SizedBox(height: 28),
        const Divider(),
        const SizedBox(height: 14),
        const Text(
          'Timetable · Твоё время для знаний',
          style: TextStyle(fontSize: 12, color: muted),
        ),
        const SizedBox(height: 4),
        const Text(
          'Все учебные данные хранятся на этом устройстве.',
          style: TextStyle(fontSize: 11, color: muted),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.value,
    required this.label,
    required this.color,
  });
  final String value, label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: const TextStyle(fontSize: 28)),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 11, color: muted)),
      ],
    ),
  );
}
