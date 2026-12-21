import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// A person drawn like the family in the logo: round head, rounded body.
class PersonFigure extends StatelessWidget {
  const PersonFigure({
    super.key,
    required this.seed,
    this.size = 48,
    this.color,
  });

  /// Any stable value (e.g. an id): the same person always gets the same color.
  final String seed;
  final double size;

  /// Forces a color (e.g. to vary people in a list). Default comes from [seed].
  final Color? color;

  static Color colorFor(String seed) {
    final hash = seed.codeUnits.fold<int>(
      7,
      (h, unit) => (h * 31 + unit) & 0x7fffffff,
    );
    return AppColors.people[hash % AppColors.people.length];
  }

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? colorFor(seed);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: CustomPaint(painter: _FigurePainter(color)),
    );
  }
}

class _FigurePainter extends CustomPainter {
  _FigurePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final w = size.width;
    final h = size.height;
    canvas.drawCircle(Offset(w / 2, h * 0.36), w * 0.15, paint);
    final body = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.27, h * 0.55, w * 0.46, h * 0.27),
      topLeft: Radius.circular(w * 0.23),
      topRight: Radius.circular(w * 0.23),
      bottomLeft: Radius.circular(w * 0.04),
      bottomRight: Radius.circular(w * 0.04),
    );
    canvas.drawRRect(body, paint);
  }

  @override
  bool shouldRepaint(_FigurePainter oldDelegate) => oldDelegate.color != color;
}
