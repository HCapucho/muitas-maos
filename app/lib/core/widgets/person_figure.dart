import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// A person drawn like the family in the logo: round head, rounded body.
class PersonFigure extends StatelessWidget {
  const PersonFigure({
    super.key,
    required this.seed,
    this.size = 48,
    this.color,
    this.circle = false,
  });

  /// Any stable value (e.g. an id): the same person always gets the same color.
  final String seed;
  final double size;

  /// Forces a color (e.g. to vary people in a list). Default comes from [seed].
  final Color? color;

  /// Round tile instead of the rounded square.
  final bool circle;

  static Color colorFor(String seed) {
    final hash = seed.codeUnits.fold<int>(
      7,
      (h, unit) => (h * 31 + unit) & 0x7fffffff,
    );
    return AppColors.people[hash % AppColors.people.length];
  }

  /// Opaque tint, so figures can overlap without showing through.
  static Color tileFor(Color color) =>
      Color.alphaBlend(color.withValues(alpha: 0.16), AppColors.white);

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? colorFor(seed);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tileFor(color),
        borderRadius: BorderRadius.circular(circle ? size / 2 : size * 0.32),
      ),
      child: CustomPaint(painter: _FigurePainter(color)),
    );
  }
}

/// Overlapping people: how many take care of someone.
class PeopleStack extends StatelessWidget {
  const PeopleStack({
    super.key,
    required this.count,
    this.size = 30,
    this.max = 3,
    this.ringColor = AppColors.white,
  });

  final int count;
  final double size;
  final int max;

  /// Ring around each figure; use the color behind the stack.
  final Color ringColor;

  @override
  Widget build(BuildContext context) {
    final shown = math.min(count, max);
    final extra = count - shown;
    final step = size * 0.64;
    final slots = shown + (extra > 0 ? 1 : 0);
    final ring = BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: ringColor, width: 2),
    );

    return ExcludeSemantics(
      child: SizedBox(
        width: size + step * (slots - 1),
        height: size,
        child: Stack(
          children: [
            for (var i = 0; i < shown; i++)
              Positioned(
                left: step * i,
                child: Container(
                  decoration: ring,
                  child: PersonFigure(
                    seed: '$i',
                    size: size - 4,
                    circle: true,
                    color: AppColors.people[i % AppColors.people.length],
                  ),
                ),
              ),
            if (extra > 0)
              Positioned(
                left: step * shown,
                child: Container(
                  width: size,
                  height: size,
                  alignment: Alignment.center,
                  decoration: ring.copyWith(color: AppColors.sand),
                  child: Text(
                    '+$extra',
                    style: TextStyle(
                      fontSize: size * 0.36,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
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
