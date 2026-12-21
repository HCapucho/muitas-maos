import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/brand.dart';
import '../../../core/widgets/motion.dart';

/// Layout shared by the login and account pages: logo on top, form in a card.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.animatedBrand = false,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  /// Plays the logo animation (used only on the first page people see).
  final bool animatedBrand;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final animate = animatedBrand && !reduceMotion(context);

    Widget wordmark = const BrandWordmark(height: 30);
    Widget card = Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.headlineSmall),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 24),
            child,
          ],
        ),
      ),
    );

    if (animate) {
      wordmark = wordmark.animate(delay: 1100.ms).fadeIn(duration: 400.ms);
      card = card
          .animate(delay: 1300.ms)
          .fadeIn(duration: 400.ms)
          .slideY(begin: 0.04, curve: Curves.easeOutCubic);
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: animatedBrand
                        ? const AnimatedBrandMark(height: 108)
                        : const BrandMark(height: 72),
                  ),
                  const SizedBox(height: 16),
                  Center(child: wordmark),
                  const SizedBox(height: 28),
                  card,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
