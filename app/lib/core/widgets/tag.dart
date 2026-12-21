import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Small pill with a role or status ("Você administra", "você").
class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.color = AppColors.teal})
    : onDark = false;

  /// For use over the teal header.
  const Tag.onDark(this.label, {super.key})
    : color = AppColors.cream,
      onDark = true;

  final String label;
  final Color color;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: ShapeDecoration(
        color: onDark
            ? AppColors.white.withValues(alpha: 0.14)
            : color.withValues(alpha: 0.12),
        shape: const StadiumBorder(),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
      ),
    );
  }
}
