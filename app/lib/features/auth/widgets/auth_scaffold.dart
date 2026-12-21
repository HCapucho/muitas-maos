import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/motion.dart';

/// Layout shared by the login and account pages: the brand over the teal,
/// the form on a cream sheet (a centered card on large screens).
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

  /// Plays the logo animation and shows the slogan (first page people see).
  final bool animatedBrand;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final animate = animatedBrand && !reduceMotion(context);
    final subtitle = this.subtitle;

    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: theme.textTheme.headlineMedium),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
        ],
        const SizedBox(height: 24),
        child,
      ],
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.teal,
        body: Stack(
          children: [
            const Positioned(
              top: -50,
              right: -120,
              child: BrandWatermark(height: 300, opacity: 0.05),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 600;
                final safe = MediaQuery.paddingOf(context);

                Widget sheet = Container(
                  width: double.infinity,
                  padding: EdgeInsets.fromLTRB(
                    24,
                    32,
                    24,
                    wide ? 28 : 28 + safe.bottom,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: wide
                        ? BorderRadius.circular(AppRadius.block)
                        : const BorderRadius.vertical(
                            top: Radius.circular(AppRadius.block),
                          ),
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: form,
                    ),
                  ),
                );
                if (animate) {
                  sheet = sheet
                      .animate(delay: 350.ms)
                      .fadeIn(duration: 350.ms)
                      .slideY(
                        begin: 0.12,
                        duration: 600.ms,
                        curve: Curves.easeOutCubic,
                      );
                }

                return CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          safe.top + (animatedBrand ? 40 : 28),
                          24,
                          animatedBrand ? 32 : 26,
                        ),
                        child: _Brand(
                          animated: animatedBrand,
                          animate: animate,
                        ),
                      ),
                    ),
                    if (wide)
                      SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 488),
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 48),
                              child: sheet,
                            ),
                          ),
                        ),
                      )
                    else
                      SliverFillRemaining(hasScrollBody: false, child: sheet),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.animated, required this.animate});

  /// Big badge with the slogan (sign in) or a smaller one (other pages).
  final bool animated;

  /// Motion allowed and wanted.
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget wordmark = BrandWordmark(
      height: animated ? 30 : 24,
      color: AppColors.cream,
    );
    Widget slogan = Text(
      'Cuidar fica leve quando é de muitas mãos.',
      textAlign: TextAlign.center,
      style: theme.textTheme.bodyLarge?.copyWith(
        color: AppColors.cream.withValues(alpha: 0.8),
      ),
    );
    if (animate) {
      wordmark = wordmark.animate(delay: 900.ms).fadeIn(duration: 400.ms);
      slogan = slogan.animate(delay: 1150.ms).fadeIn(duration: 400.ms);
    }

    return Column(
      children: [
        BrandBadge(size: animated ? 112 : 76, animated: animated),
        SizedBox(height: animated ? 22 : 16),
        wordmark,
        if (animated) ...[const SizedBox(height: 10), slogan],
      ],
    );
  }
}
