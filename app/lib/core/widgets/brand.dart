import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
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
  const AnimatedBrandMark({super.key, this.height = 120, this.delay});

  final double height;

  /// Wait before starting (e.g. while the badge around it appears).
  final Duration? delay;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return BrandMark(height: height);

    final start = delay ?? Duration.zero;
    Widget part(String name) =>
        Positioned.fill(child: SvgPicture.asset(_path(name)));

    return SizedBox(
      height: height,
      width: height * _symbolRatio,
      child: Stack(
        children: [
          part('house')
              .animate(delay: start)
              .fadeIn(duration: 350.ms)
              .scaleXY(begin: 0.94, curve: Curves.easeOut),
          part('people')
              .animate(delay: start + 250.ms)
              .fadeIn(duration: 300.ms)
              .slideY(begin: 0.12, curve: Curves.easeOutCubic),
          ..._hands(part, start + 500.ms, height),
        ],
      ),
    );
  }
}

/// Only the two hands and the heart, cropped from the top of the symbol.
/// Used where the app talks about inviting someone to help.
class BrandHands extends StatelessWidget {
  const BrandHands({super.key, this.width = 140, this.animated = true});

  final double width;
  final bool animated;

  /// Part of the drawing height taken by the hands and the heart.
  static const _crop = 0.62;

  @override
  Widget build(BuildContext context) {
    final height = width / _symbolRatio;
    final play = animated && !reduceMotion(context);

    Widget part(String name) =>
        Positioned.fill(child: SvgPicture.asset(_path(name)));

    return SizedBox(
      width: width,
      height: height * _crop,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: height,
          maxHeight: height,
          child: Stack(
            children: play
                ? _hands(part, 150.ms, height)
                : [part('hand_left'), part('hand_right'), part('heart')],
          ),
        ),
      ),
    );
  }
}

List<Widget> _hands(
  Widget Function(String) part,
  Duration start,
  double height,
) => [
  part('hand_left')
      .animate(delay: start)
      .fadeIn(duration: 250.ms)
      .slideX(begin: -0.22, duration: 650.ms, curve: Curves.easeOutBack),
  part('hand_right')
      .animate(delay: start)
      .fadeIn(duration: 250.ms)
      .slideX(begin: 0.22, duration: 650.ms, curve: Curves.easeOutBack),
  part('heart')
      .animate(delay: start + 500.ms)
      .fadeIn(duration: 200.ms)
      .scaleXY(begin: 0.2, duration: 700.ms, curve: Curves.elasticOut),
];

/// The symbol on a cream tile, like the app icon. Used over the teal.
class BrandBadge extends StatelessWidget {
  const BrandBadge({super.key, this.size = 40, this.animated = false});

  final double size;

  /// Plays the symbol animation after the tile appears.
  final bool animated;

  @override
  Widget build(BuildContext context) {
    final play = animated && !reduceMotion(context);
    final markHeight = size * 0.6;
    final badge = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: size >= 64 ? AppShadows.raised : null,
      ),
      child: play
          ? AnimatedBrandMark(height: markHeight, delay: 250.ms)
          : BrandMark(height: markHeight),
    );
    if (!play) return badge;
    return badge
        .animate()
        .fadeIn(duration: 300.ms)
        .scaleXY(begin: 0.7, duration: 500.ms, curve: Curves.easeOutBack);
  }
}

/// House and hands in a single faint color, as a background detail.
class BrandWatermark extends StatelessWidget {
  const BrandWatermark({
    super.key,
    this.height = 200,
    this.color = AppColors.white,
    this.opacity = 0.07,
  });

  final double height;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final filter = ColorFilter.mode(color, BlendMode.srcIn);
    return ExcludeSemantics(
      child: Opacity(
        // One layer for the whole drawing, so overlaps don't get darker.
        opacity: opacity,
        child: SizedBox(
          height: height,
          width: height * _symbolRatio,
          child: Stack(
            children: [
              for (final part in const ['house', 'hand_left', 'hand_right'])
                Positioned.fill(
                  child: SvgPicture.asset(_path(part), colorFilter: filter),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The name "Muitas Mãos" as drawn in the logo.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.height = 32, this.color});

  final double height;

  /// Recolors the letters (e.g. cream over the teal header).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color = this.color;
    return SvgPicture.asset(
      'assets/brand/logo_wordmark.svg',
      height: height,
      semanticsLabel: 'Muitas Mãos',
      colorFilter: color == null
          ? null
          : ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}

const _parts = ['house', 'people', 'hand_left', 'hand_right', 'heart'];

String _path(String part) => 'assets/brand/parts/$part.svg';
