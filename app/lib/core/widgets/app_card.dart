import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'motion.dart';

/// White card with the brand shadow. When tappable, it sinks a little
/// while pressed.
class AppCard extends StatefulWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.card);
    final content = Padding(padding: widget.padding, child: widget.child);
    final onTap = widget.onTap;

    return AnimatedScale(
      scale: _pressed && !reduceMotion(context) ? 0.98 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: AppShadows.card,
        ),
        child: Material(
          color: AppColors.white,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: onTap == null
              ? content
              : InkWell(
                  onTap: onTap,
                  onHighlightChanged: (value) =>
                      setState(() => _pressed = value),
                  child: content,
                ),
        ),
      ),
    );
  }
}
