import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_layout.dart';
import '../../../../core/utils/channel_identity.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/channel_logo.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/channel.dart';

/// The home hero: a broadcast monitor for the channel that is on now, with
/// manual paging for remotes and touch.
class FeaturedHero extends StatefulWidget {
  const FeaturedHero({
    super.key,
    required this.channels,
    required this.catalog,
    required this.onSelect,
    required this.onBrowseCategory,
    required this.isFavorite,
    required this.onToggleFavorite,
    this.reduceMotion = false,
    this.resumeChannelId,
  });

  final List<Channel> channels;
  final Catalog catalog;
  final ValueChanged<Channel> onSelect;
  final ValueChanged<Category> onBrowseCategory;
  final bool Function(Channel) isFavorite;
  final ValueChanged<Channel> onToggleFavorite;
  final bool reduceMotion;
  final String? resumeChannelId;

  @override
  State<FeaturedHero> createState() => _FeaturedHeroState();
}

class _FeaturedHeroState extends State<FeaturedHero> {
  final PageController _pageController = PageController();
  int _index = 0;

  @override
  void didUpdateWidget(FeaturedHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.channels.length != widget.channels.length) {
      _index = _index.clamp(0, widget.channels.length - 1);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_pageController.hasClients) return;
        _pageController.jumpToPage(_index);
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _step(int delta) {
    if (widget.channels.length < 2) return;
    final next = (_index + delta) % widget.channels.length;
    final target = next < 0 ? next + widget.channels.length : next;
    _pageController.animateToPage(
      target,
      duration: Motion.slow,
      curve: Motion.emphasized,
    );
  }

  /// The compact card hugs its content. Measuring the real slide keeps the
  /// banner from reserving dead space while still leaving room for two-line
  /// titles and larger text settings.
  double _heightFor(BuildContext context, AppLayout layout) {
    if (!layout.isCompact) return layout.heroHeight;
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final width = math.min(
      MediaQuery.sizeOf(context).width,
      layout.maxContentWidth,
    );
    final textWidth = math.max(1.0, width - Space.lg * 2);
    final titleStyle = theme.textTheme.displayLarge!.copyWith(
      fontSize: 27,
      height: 1.03,
    );
    final metaStyle = theme.textTheme.bodyMedium!;
    final statusStyle = theme.textTheme.labelMedium!;
    final statusHeight = math.max(
      scaler.scale(statusStyle.fontSize!) * (statusStyle.height ?? 1.2),
      scaler.scale(9),
    );
    final metaHeight =
        scaler.scale(metaStyle.fontSize!) * (metaStyle.height ?? 1.5);
    var titleHeight = 0.0;
    for (final channel in widget.channels) {
      final title = TextPainter(
        text: TextSpan(text: channel.name, style: titleStyle),
        maxLines: 2,
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(maxWidth: textWidth);
      titleHeight = math.max(titleHeight, title.height);
    }
    return (Space.lg +
            statusHeight +
            8 +
            titleHeight +
            6 +
            metaHeight +
            Space.md +
            46 +
            Space.lg +
            // A few pixels of breathing room absorb font-metric rounding in
            // the measured title so the slide never trips a flex overflow.
            10)
        .ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.channels.isEmpty) return const SizedBox.shrink();
    final layout = AppLayout.of(context);
    final height = _heightFor(context, layout);
    final gutter = Space.lg;
    return SizedBox(
      height: height,
      child: AnimatedBuilder(
        animation: _pageController,
        builder: (context, _) {
          final page = _pageController.hasClients
              ? (_pageController.page ?? _index.toDouble())
              : _index.toDouble();
          return Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                itemCount: widget.channels.length,
                onPageChanged: (index) => setState(() => _index = index),
                itemBuilder: (context, index) {
                  final channel = widget.channels[index];
                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: gutter),
                    child: _HeroSlide(
                      channel: channel,
                      catalog: widget.catalog,
                      compact: layout.isCompact,
                      isFavorite: widget.isFavorite(channel),
                      isResume: channel.id == widget.resumeChannelId,
                      parallax: widget.reduceMotion
                          ? 0
                          : (page - index).clamp(-1.0, 1.0),
                      onWatch: () => widget.onSelect(channel),
                      onToggleFavorite: () => widget.onToggleFavorite(channel),
                      onBrowseCategory: () => widget.onBrowseCategory(
                        widget.catalog.categoryById(channel.categoryId) ??
                            Category(id: channel.categoryId, name: 'Channels'),
                      ),
                    ),
                  );
                },
              ),
              if (widget.channels.length > 1)
                Positioned(
                  left: gutter,
                  right: gutter,
                  bottom: 0,
                  child: IgnorePointer(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(Radii.xl),
                      ),
                      child: _HeroProgress(
                        index: _index,
                        count: widget.channels.length,
                      ),
                    ),
                  ),
                ),
              if (widget.channels.length > 1 &&
                  !layout.isCompact &&
                  layout.heroHeight >= 340)
                Positioned(
                  top: 14,
                  right: gutter + 14,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.background.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(Radii.md),
                      border: Border.all(color: AppColors.border),
                      boxShadow: Elevation.card,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FocusIconButton(
                            icon: Icons.chevron_left_rounded,
                            tooltip: 'Previous channel',
                            onPressed: () => _step(-1),
                            size: 32,
                            dense: true,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              '${_index + 1} / ${widget.channels.length}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: AppColors.textSecondary,
                                  ),
                            ),
                          ),
                          FocusIconButton(
                            icon: Icons.chevron_right_rounded,
                            tooltip: 'Next channel',
                            onPressed: () => _step(1),
                            size: 32,
                            dense: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// A hairline progress track that slides to the active hero page.
class _HeroProgress extends StatelessWidget {
  const _HeroProgress({required this.index, required this.count});

  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 2,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segment = constraints.maxWidth / count;
          return Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(color: Colors.white.withValues(alpha: 0.07)),
              ),
              AnimatedPositioned(
                duration: Motion.slow,
                curve: Motion.emphasized,
                left: segment * index,
                width: segment,
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppColors.signalGradient,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.5),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HeroSlide extends StatelessWidget {
  const _HeroSlide({
    required this.channel,
    required this.catalog,
    required this.compact,
    required this.isFavorite,
    required this.isResume,
    required this.parallax,
    required this.onWatch,
    required this.onToggleFavorite,
    required this.onBrowseCategory,
  });

  final Channel channel;
  final Catalog catalog;
  final bool compact;
  final bool isFavorite;
  final bool isResume;
  final double parallax;
  final VoidCallback onWatch;
  final VoidCallback onToggleFavorite;
  final VoidCallback onBrowseCategory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final large = AppLayout.of(context).isTelevisionFriendly;
    final category = catalog.categoryName(channel.categoryId);
    final palette = ChannelIdentity.palette(channel.name);
    final settle = 1 - parallax.abs();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.xl),
        border: Border.all(color: AppColors.borderStrong),
        boxShadow: [
          ...Elevation.card,
          BoxShadow(
            color: palette[1].withValues(alpha: 0.10),
            blurRadius: 40,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.xl),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // The channel's own colour, dimmed to a broadcast-black stage.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(-1 + parallax * 0.16, -1),
                  end: Alignment(1, 1),
                  colors: [
                    Color.lerp(palette[0], AppColors.surfaceHigh, 0.62)!,
                    Color.lerp(palette[0], AppColors.ink, 0.90)!,
                  ],
                ),
              ),
            ),
            // Glass edge to catch the ambient light.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0x14FFFFFF), Color(0x00FFFFFF)],
                  stops: [0, 0.45],
                ),
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: AppColors.heroScrim),
              ),
            ),
            // The plate is drawn above the scrim so the artwork keeps its real
            // brightness instead of being washed into the dark stage.
            Positioned(
              top: compact ? 16 : null,
              bottom: compact ? null : 0,
              right: compact ? 16 : 44,
              child: Transform.translate(
                offset: Offset(-parallax * 30, parallax.abs() * 4),
                child: Transform.scale(
                  scale: 1 + settle * 0.025,
                  child: ChannelLogo(
                    name: channel.name,
                    logoUrl: channel.logoUrl,
                    size: compact ? 84 : (large ? 168 : 126),
                    showPlate: channel.hasLogo,
                    lightPlate: true,
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                compact ? Space.lg : Space.xxl,
                compact ? Space.lg : Space.xxl,
                compact ? Space.lg : Space.xxl,
                compact ? Space.lg : Space.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Text(
                        isResume ? 'Continue watching' : 'On now',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: isResume
                              ? AppColors.primaryBright
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const LiveBadge(compact: true),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Text(
                      channel.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontSize: compact ? 27 : (large ? 46 : 38),
                        height: 1.03,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    [
                      category,
                      if (channel.number != null) 'Channel ${channel.number}',
                    ].join('  ·  '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                  SizedBox(height: compact ? Space.md : Space.lg),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppButton(
                        label: 'Watch live',
                        icon: Icons.play_arrow_rounded,
                        onPressed: onWatch,
                      ),
                      if (!compact)
                        AppButton(
                          label: 'More channels',
                          primary: false,
                          onPressed: onBrowseCategory,
                        ),
                      FocusableCard(
                        onSelect: onToggleFavorite,
                        borderRadius: Radii.pill,
                        scale: 1.05,
                        semanticLabel: isFavorite
                            ? 'Remove from favourites'
                            : 'Add to favourites',
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppColors.ink.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(Radii.pill),
                          ),
                          child: Icon(
                            isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 19,
                            color: isFavorite
                                ? AppColors.primaryBright
                                : AppColors.paper,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
