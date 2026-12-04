import 'dart:async';
// Compatibility with Flutter versions before the Cupertino package extraction.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
// Compatibility with Flutter versions before the Material package extraction.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../app/planner_controller.dart';
import 'editors.dart';
import 'planner_screens.dart';
import 'theme.dart';

class PlannerApp extends StatelessWidget {
  const PlannerApp({super.key, required this.controller});
  final PlannerController controller;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Timetable',
    debugShowCheckedModeBanner: false,
    theme: plannerTheme(),
    locale: const Locale('ru'),
    supportedLocales: const [Locale('ru')],
    // ignore: deprecated_member_use
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: PlannerShell(controller: controller),
  );
}

class PlannerShell extends StatefulWidget {
  const PlannerShell({super.key, required this.controller});
  final PlannerController controller;
  @override
  State<PlannerShell> createState() => _PlannerShellState();
}

class _PlannerShellState extends State<PlannerShell>
    with WidgetsBindingObserver {
  int _tab = 0;
  bool _cards = false;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.controller.load();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.white,
        ),
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                if (controller.error != null ||
                    controller.reminderError != null)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFFFFF3E5),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            controller.error ?? controller.reminderError!,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        TextButton(
                          onPressed: controller.busy ? null : controller.load,
                          child: const Text('Повторить'),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: !controller.ready
                      ? Center(
                          child: controller.busy
                              ? const CircularProgressIndicator()
                              : FilledButton(
                                  onPressed: controller.load,
                                  child: const Text('Открыть планировщик'),
                                ),
                        )
                      : switch (_tab) {
                          0 => HomeScreen(
                            controller: controller,
                            onTasks: () => setState(() {
                              _tab = 1;
                              _cards = false;
                            }),
                            onCards: () => setState(() {
                              _tab = 1;
                              _cards = true;
                            }),
                            onTimetable: () => setState(() => _tab = 2),
                            onProfile: () => setState(() => _tab = 3),
                          ),
                          1 => TasksScreen(
                            controller: controller,
                            initialCards: _cards,
                            onCardsChanged: (value) =>
                                setState(() => _cards = value),
                          ),
                          2 => TimetableScreen(controller: controller),
                          _ => ProfileScreen(controller: controller),
                        },
                ),
              ],
            ),
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFECECF1))),
              boxShadow: [
                BoxShadow(
                  color: Color(0x08000000),
                  blurRadius: 16,
                  offset: Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 9,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(4, (i) {
                    const icons = [
                      CupertinoIcons.house,
                      CupertinoIcons.square_pencil,
                      CupertinoIcons.calendar_badge_plus,
                      CupertinoIcons.person_crop_circle,
                    ];
                    const labels = [
                      'Главная',
                      'Задания',
                      'Расписание',
                      'Профиль',
                    ];
                    return Semantics(
                      selected: _tab == i,
                      child: IconButton(
                        tooltip: labels[i],
                        onPressed: () => setState(() => _tab = i),
                        icon: Icon(
                          icons[i],
                          size: 28,
                          color: _tab == i ? ink : const Color(0xFF969696),
                        ),
                        style: IconButton.styleFrom(
                          minimumSize: const Size(58, 48),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
          floatingActionButton: _tab != 1
              ? null
              : FloatingActionButton.small(
                  tooltip: 'Добавить',
                  backgroundColor: const Color(0xFFE6ECFA),
                  foregroundColor: blue,
                  elevation: 0,
                  onPressed: controller.busy
                      ? null
                      : () => editRecord(
                          context,
                          controller,
                          _cards ? 'flashcards' : 'tasks',
                        ),
                  child: const Icon(Icons.add),
                ),
        ),
      );
    },
  );
}
