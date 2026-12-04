// Compatibility with Flutter versions before the Material package extraction.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

const ink = Color(0xFF16171B);
const muted = Color(0xFF8B8D98);
const blue = Color(0xFF536CA5);
const subjectColors = [
  Color(0xFFEEE0F5),
  Color(0xFFE0E8FF),
  Color(0xFFD9F4DF),
  Color(0xFFFFEAD7),
  Color(0xFFFADFE7),
  Color(0xFFDAF0F1),
];
const subjectInks = [
  Color(0xFF82649B),
  Color(0xFF627FAF),
  Color(0xFF599969),
  Color(0xFFAE8052),
  Color(0xFFAE6B83),
  Color(0xFF5D9599),
];
Color subjectColor(int n) => subjectColors[n.abs() % subjectColors.length];
Color subjectInk(int n) => subjectInks[n.abs() % subjectInks.length];

ThemeData plannerTheme() => ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: Colors.white,
  colorScheme: ColorScheme.fromSeed(
    seedColor: blue,
    primary: blue,
    surface: Colors.white,
  ),
  fontFamily: 'Roboto',
  textTheme: const TextTheme(
    headlineMedium: TextStyle(
      fontSize: 26,
      fontWeight: FontWeight.w400,
      color: ink,
      letterSpacing: -.8,
    ),
    titleLarge: TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w400,
      color: ink,
      letterSpacing: -.5,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w500,
      color: ink,
    ),
    bodyLarge: TextStyle(fontSize: 16, color: ink, height: 1.4),
    bodyMedium: TextStyle(fontSize: 14, color: ink, height: 1.4),
    bodySmall: TextStyle(fontSize: 12, color: muted, height: 1.4),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    centerTitle: false,
  ),
  dividerColor: const Color(0xFFEFEFF2),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xFFF7F8FA),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 50),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48),
      side: const BorderSide(color: Color(0xFFE3E5EC)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  ),
  chipTheme: ChipThemeData(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
    side: const BorderSide(color: Color(0xFFE9EAF0)),
    backgroundColor: Colors.white,
    selectedColor: const Color(0xFFE6ECF9),
    labelStyle: const TextStyle(fontSize: 12),
  ),
);

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.auto_stories_outlined,
    this.action,
  });
  final String title, message;
  final IconData icon;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 12),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F3FA),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Icon(icon, size: 30, color: blue),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          message,
          style: const TextStyle(color: muted, height: 1.5),
          textAlign: TextAlign.center,
        ),
        if (action != null) ...[const SizedBox(height: 20), action!],
      ],
    ),
  );
}

class GraphIllustration extends StatelessWidget {
  const GraphIllustration({super.key});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(88, 88), painter: _GraphPainter());
}

class _GraphPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF6886BB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final (x, h) in [(12.0, 24.0), (34.0, 38.0), (56.0, 29.0)]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 77 - h, 11, h),
          const Radius.circular(2),
        ),
        p,
      );
    }
    final points = [
      const Offset(17, 40),
      const Offset(39, 20),
      const Offset(61, 31),
      const Offset(80, 7),
    ];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      line.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(line, p);
    for (final point in points) {
      canvas.drawCircle(point, 5, Paint()..color = const Color(0xFFD0DDF3));
      canvas.drawCircle(point, 5, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
