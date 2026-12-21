import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// Width / height of the symbol drawing (see assets/brand/parts).
const _symbolRatio = 656 / 600;

/// The logo symbol (house, hands, heart and family).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.height = 64});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: height * _symbolRatio,
      child: Stack(
        children: [
          for (final part in _parts)
            Positioned.fill(child: SvgPicture.asset(_path(part))),
        ],
      ),
    );
  }
}

/// The symbol assembling itself: the house appears, the family rises,
/// the two hands meet over the roof and the heart beats.
class AnimatedBrandMark extends StatelessWidget {
  const AnimatedBrandMark({super.key, this.height = 120});

  final double height;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return BrandMark(height: height);

    Widget part(String name) =>
        Positioned.fill(child: SvgPicture.asset(_path(name)));

    return SizedBox(
      height: height,
      width: height * _symbolRatio,
      child: Stack(
        children: [
          part('house')
              .animate()
              .fadeIn(duration: 350.ms)
              .scaleXY(begin: 0.94, curve: Curves.easeOut),
          part('people')
              .animate(delay: 250.ms)
              .fadeIn(duration: 300.ms)
              .slideY(begin: 0.12, curve: Curves.easeOutCubic),
          part('hand_left')
              .animate(delay: 500.ms)
              .fadeIn(duration: 250.ms)
              .slideX(
                begin: -0.22,
                duration: 650.ms,
                curve: Curves.easeOutBack,
              ),
          part('hand_right')
              .animate(delay: 500.ms)
              .fadeIn(duration: 250.ms)
              .slideX(begin: 0.22, duration: 650.ms, curve: Curves.easeOutBack),
          part('heart')
              .animate(delay: 1000.ms)
              .fadeIn(duration: 200.ms)
              .scaleXY(begin: 0.2, duration: 700.ms, curve: Curves.elasticOut),
        ],
      ),
    );
  }
}

/// The name "Muitas Mãos" as drawn in the logo.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.height = 32});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/brand/logo_wordmark.svg',
      height: height,
      semanticsLabel: 'Muitas Mãos',
    );
  }
}

const _parts = ['house', 'people', 'hand_left', 'hand_right', 'heart'];

String _path(String part) => 'assets/brand/parts/$part.svg';
