import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'brand.dart';

/// Max width of the main content on large screens.
const contentMaxWidth = 640.0;

/// Page with the teal header (the "roof") over a cream sheet.
/// On scroll the header shrinks to a bar and [hero] fades out.
class HeaderPage extends StatelessWidget {
  const HeaderPage({
    super.key,
    required this.leading,
    this.trailing,
    this.title,
    required this.hero,
    this.heroHeight = 104,
    required this.slivers,
    this.floatingActionButton,
    this.onRefresh,
  });

  final Widget leading;
  final Widget? trailing;

  /// Shown in the bar once the header is collapsed.
  final String? title;

  /// Big content of the expanded header (greeting, person, page title).
  final Widget hero;
  final double heroHeight;

  /// Page content. Wrap each one in [SliverContent] to align with the header.
  final List<Widget> slivers;
  final Widget? floatingActionButton;

  /// Pull down to reload (other people may have changed something).
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final onRefresh = this.onRefresh;
    final scroll = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _HeaderDelegate(
            topInset: MediaQuery.paddingOf(context).top,
            leading: leading,
            trailing: trailing,
            title: title,
            hero: hero,
            heroHeight: heroHeight,
          ),
        ),
        ...slivers,
      ],
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        floatingActionButton: floatingActionButton,
        body: onRefresh == null
            ? scroll
            : RefreshIndicator(
                onRefresh: onRefresh,
                color: AppColors.teal,
                backgroundColor: AppColors.white,
                edgeOffset: MediaQuery.paddingOf(context).top + 60,
                child: scroll,
              ),
      ),
    );
  }
}

class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  _HeaderDelegate({
    required this.topInset,
    required this.leading,
    required this.trailing,
    required this.title,
    required this.hero,
    required this.heroHeight,
  });

  static const _bar = 60.0;

  /// Rounded top of the cream sheet, drawn at the bottom of the header.
  static const _lip = AppRadius.block;

  final double topInset;
  final Widget leading;
  final Widget? trailing;
  final String? title;
  final Widget hero;
  final double heroHeight;

  @override
  double get minExtent => topInset + _bar + _lip;

  @override
  double get maxExtent => minExtent + heroHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final t = (shrinkOffset / heroHeight).clamp(0.0, 1.0);
    final heroOpacity = (1 - t * 1.7).clamp(0.0, 1.0);
    final titleOpacity = ((t - 0.6) / 0.4).clamp(0.0, 1.0);
    final title = this.title;

    return ClipRect(
      child: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: AppColors.teal)),
          Positioned.fill(
            bottom: _lip,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: contentMaxWidth + 40,
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      right: -34,
                      top: topInset + 6 - shrinkOffset * 0.35,
                      child: const BrandWatermark(height: 200),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      top: topInset + _bar - shrinkOffset * 0.5,
                      height: heroHeight,
                      child: IgnorePointer(
                        ignoring: heroOpacity == 0,
                        child: Opacity(
                          opacity: heroOpacity,
                          child: Align(
                            alignment: Alignment.bottomLeft,
                            child: hero,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      right: 12,
                      top: topInset,
                      height: _bar,
                      child: Row(
                        children: [
                          leading,
                          const SizedBox(width: 8),
                          Expanded(
                            child: title == null
                                ? const SizedBox.shrink()
                                : Opacity(
                                    opacity: titleOpacity,
                                    child: Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(color: AppColors.cream),
                                    ),
                                  ),
                          ),
                          ?trailing,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: _lip,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadius.block),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_HeaderDelegate oldDelegate) => true;
}

/// Aligns page content with the header and limits its width.
class SliverContent extends StatelessWidget {
  const SliverContent({
    super.key,
    required this.sliver,
    this.top = 4,
    this.bottom = 32,
  });

  final Widget sliver;
  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final side = math.max(
          20.0,
          (constraints.crossAxisExtent - contentMaxWidth) / 2,
        );
        return SliverPadding(
          padding: EdgeInsets.fromLTRB(side, top, side, bottom + safeBottom),
          sliver: sliver,
        );
      },
    );
  }
}

/// Hero of a page inside a person: the person name above the page title.
class SectionHero extends StatelessWidget {
  const SectionHero({super.key, required this.title, this.context});

  final String title;

  /// Small text above the title (usually the person name).
  final String? context;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final above = this.context;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (above != null)
            Text(
              above,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.cream.withValues(alpha: 0.78),
              ),
            ),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: AppColors.cream,
            ),
          ),
        ],
      ),
    );
  }
}

/// Back arrow for the teal header.
class HeaderBackButton extends StatelessWidget {
  const HeaderBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Voltar',
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.white.withValues(alpha: 0.12),
        foregroundColor: AppColors.cream,
      ),
      icon: const Icon(Icons.arrow_back_rounded),
    );
  }
}

/// Title of a block of content, with an optional count beside it.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.count, this.trailing});

  final String text;
  final int? count;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    final trailing = this.trailing;
    return Row(
      children: [
        Text(text, style: Theme.of(context).textTheme.titleLarge),
        if (count != null) ...[
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: const ShapeDecoration(
              color: AppColors.sand,
              shape: StadiumBorder(),
            ),
            child: Text(
              '$count',
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: AppColors.inkSoft),
            ),
          ),
        ],
        if (trailing != null) ...[const Spacer(), trailing],
      ],
    );
  }
}
