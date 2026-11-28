import 'package:flutter/material.dart';

abstract final class RaizColors {
  static const deep = Color(0xFF1B4332);
  static const green = Color(0xFF2D6A4F);
  static const ever = Color(0xFF081C15);
  static const sage = Color(0xFF52B788);
  static const mint = Color(0xFFD8F3DC);
  static const subtle = Color(0xFFE7F0E0);
  static const terracotta = Color(0xFFE07A5F);
  static const blue = Color(0xFF0288D1);
  static const blueBg = Color(0xFFE1F5FE);
  static const bg = Color(0xFFF7FAF6);
  static const card = Colors.white;
  static const field = Color(0xFFF3F7F0);
  static const border = Color(0xFFDCE5D9);
  static const text = Color(0xFF203A2C);
  static const muted = Color(0xFF5C715B);
}

ThemeData buildRaizTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: RaizColors.deep,
      primary: RaizColors.deep,
      secondary: RaizColors.green,
      surface: RaizColors.card,
      onSurface: RaizColors.text,
    ),
  );
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(10),
  );
  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: RaizColors.border),
  );
  return base.copyWith(
    scaffoldBackgroundColor: RaizColors.bg,
    textTheme: base.textTheme.copyWith(
      headlineLarge: base.textTheme.headlineLarge?.copyWith(
        fontFamily: 'serif',
        fontFamilyFallback: const ['Georgia'],
        color: RaizColors.deep,
      ),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontFamily: 'serif',
        fontFamilyFallback: const ['Georgia'],
        color: RaizColors.deep,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: RaizColors.card,
      foregroundColor: RaizColors.text,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: RaizColors.border)),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: RaizColors.card,
      indicatorColor: RaizColors.subtle,
      elevation: 0,
      height: 68,
    ),
    cardTheme: CardThemeData(
      color: RaizColors.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: RaizColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: RaizColors.field,
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: fieldBorder.copyWith(
        borderSide: const BorderSide(color: RaizColors.green, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: buttonShape,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: buttonShape,
        side: const BorderSide(color: RaizColors.border),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

class RaizAppBarTitle extends StatelessWidget {
  const RaizAppBarTitle({
    required this.title,
    required this.subtitle,
    super.key,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const ExcludeSemantics(
          child: CustomPaint(size: Size.square(32), painter: _RaizMark()),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: RaizColors.deep,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: RaizColors.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Geometria do favicon da web, desenhada sem dependência de um leitor SVG.
class _RaizMark extends CustomPainter {
  const _RaizMark();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 64, size.height / 64);
    canvas.drawRRect(
      RRect.fromLTRBR(0, 0, 64, 64, const Radius.circular(15)),
      Paint()..color = RaizColors.deep,
    );
    final leaves = Path()
      ..moveTo(30, 47)
      ..cubicTo(11, 43, 10, 20, 12, 17)
      ..cubicTo(31, 16, 37, 29, 30, 47)
      ..close()
      ..moveTo(35, 40)
      ..cubicTo(33, 22, 42, 14, 54, 13)
      ..cubicTo(55, 29, 48, 39, 35, 40)
      ..close();
    canvas.drawPath(leaves, Paint()..color = const Color(0xFF74C69D));
    canvas.drawLine(
      const Offset(31, 31),
      const Offset(31, 54),
      Paint()
        ..color = Colors.white
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RaizMark oldDelegate) => false;
}
