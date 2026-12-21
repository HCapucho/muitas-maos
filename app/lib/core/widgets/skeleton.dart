import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'motion.dart';

/// Placeholder block shown while content loads, with a soft shimmer.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = AppRadius.control,
    this.color = AppColors.sand,
    this.shimmer = AppColors.cream,
  });

  /// Over the teal header.
  const SkeletonBox.onDark({
    super.key,
    this.width,
    required this.height,
    this.radius = AppRadius.control,
  }) : color = const Color(0x24FFFFFF),
       shimmer = const Color(0x33FFFFFF);

  final double? width;
  final double height;
  final double radius;
  final Color color;
  final Color shimmer;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
    if (reduceMotion(context)) return box;
    return box
        .animate(onPlay: (controller) => controller.repeat())
        .shimmer(duration: 1400.ms, color: shimmer);
  }
}
