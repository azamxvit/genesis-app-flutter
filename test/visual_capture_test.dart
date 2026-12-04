import 'dart:io';
import 'dart:ui' as ui;
// Compatibility with Flutter versions before the Material package extraction.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:genesis_app_flutter/data/planner_repository.dart';
import 'package:genesis_app_flutter/app/planner_controller.dart';
import 'package:genesis_app_flutter/services/reminders.dart';
import 'package:genesis_app_flutter/ui/planner_app.dart';

void main() {
  testWidgets('capture populated reference screens', (tester) async {
    if (const bool.fromEnvironment('CAPTURE_VISUALS')) {
      final root = Platform.environment['FLUTTER_ROOT'];
      if (root != null) {
        final fonts = FontLoader('Roboto');
        fonts.addFont(
          Future.value(
            ByteData.sublistView(
              File(
                '$root/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
              ).readAsBytesSync(),
            ),
          ),
        );
        await fonts.load();
      }
      for (final entry in {
        'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
        'packages/cupertino_icons/CupertinoIcons':
            'packages/cupertino_icons/assets/CupertinoIcons.ttf',
      }.entries) {
        final loader = FontLoader(entry.key)
          ..addFont(rootBundle.load(entry.value));
        await loader.load();
      }
    }
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    sqfliteFfiInit();
    final repo = await PlannerRepository.open(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    final controller = PlannerController(
      repo,
      SilentReminders(),
      now: () => DateTime(2026, 12, 4, 9),
    );
    await controller.load();
    await controller.loadExamples();
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: PlannerApp(controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> capture(String name) async {
      expect(tester.takeException(), isNull);
      if (!const bool.fromEnvironment('CAPTURE_VISUALS')) return;
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        final folder = Directory('build/screenshots')
          ..createSync(recursive: true);
        await File(
          '${folder.path}/$name.png',
        ).writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
    }

    await capture('home');
    await tester.tap(find.byTooltip('Расписание'));
    await tester.pumpAndSettle();
    await capture('timetable');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    controller.dispose();
    await repo.close();
    await tester.pumpAndSettle();
  });
}
