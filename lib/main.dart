import 'package:flutter/foundation.dart';
// Compatibility with Flutter versions before the Material package extraction.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'app/planner_controller.dart';
import 'data/planner_repository.dart';
import 'services/reminders.dart';
import 'ui/planner_app.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _Startup());
}

class _Startup extends StatefulWidget {
  const _Startup();
  @override
  State<_Startup> createState() => _StartupState();
}

class _StartupState extends State<_Startup> {
  late Future<PlannerController> _opening;
  PlannerController? _controller;
  @override
  void initState() {
    super.initState();
    _opening = open();
  }

  Future<PlannerController> open() async {
    final repository = await PlannerRepository.open();
    final controller = PlannerController(
      repository,
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? AndroidReminders()
          : SilentReminders(),
    );
    await controller.load();
    if (!mounted) {
      controller.dispose();
      await repository.close();
    } else {
      _controller = controller;
    }
    return controller;
  }

  @override
  void dispose() {
    _controller?.dispose();
    _controller?.repository.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<PlannerController>(
    future: _opening,
    builder: (context, snapshot) {
      if (snapshot.hasData) return PlannerApp(controller: snapshot.data!);
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: plannerTheme(),
        home: Scaffold(
          body: Center(
            child: snapshot.hasError
                ? Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.menu_book_outlined,
                          color: blue,
                          size: 48,
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Не удалось открыть планировщик',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => setState(() => _opening = open()),
                          child: const Text('Повторить'),
                        ),
                      ],
                    ),
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    },
  );
}
