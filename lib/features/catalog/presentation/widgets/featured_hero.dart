import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_layout.dart';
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
    final copyWidth = math.max(1.0, width - Space.lg * 4 - 128 - Space.lg);
    final titleStyle = theme.textTheme.displaySmall!.copyWith(
      fontSize: 23,
      height: 1.1,
    );
    final metaStyle = theme.textTheme.bodyMedium!;
    final statusStyle = theme.textTheme.labelMedium!;
    final statusHeight = math.max(
      scaler.scale(statusStyle.fontSize!) * (statusStyle.height ?? 1.2),
      scaler.scale(9),
    );
    final metaHeight =
        scaler.scale(metaStyle.fontSize!) * (metaStyle.height ?? 1.5);
    var rowHeight = 80.0; // The 128dp monitor at 16:10.
    for (final channel in widget.channels) {
      final title = TextPainter(
        text: TextSpan(text: channel.name, style: titleStyle),
        maxLines: 2,
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(maxWidth: copyWidth);
      final copyHeight = statusHeight + 8 + title.height + 6 + metaHeight;
      rowHeight = math.max(rowHeight, copyHeight);
    }
    return (rowHeight + Space.lg * 2 + Space.md + 44 + Space.sm).ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.channels.isEmpty) return const SizedBox.shrink();
    final layout = AppLayout.of(context);
    final height = _heightFor(context, layout);
    final gutter = Space.lg;
    return SizedBox(
      height: height,
      child: Stack(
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
    required this.onWatch,
    required this.onToggleFavorite,
    required this.onBrowseCategory,
  });

  final Channel channel;
  final Catalog catalog;
  final bool compact;
  final bool isFavorite;
  final bool isResume;
  final VoidCallback onWatch;
  final VoidCallback onToggleFavorite;
  final VoidCallback onBrowseCategory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final large = AppLayout.of(context).isTelevisionFriendly;
    final category = catalog.categoryName(channel.categoryId);

    final monitor = _ChannelMonitor(
      channel: channel,
      category: category,
      compact: compact,
      large: large,
    );

    final status = Row(
      children: [
        Text(
          isResume ? 'Continue watching' : 'On now',
          style: theme.textTheme.labelMedium?.copyWith(
            color: isResume ? AppColors.primaryBright : AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 10),
        const LiveBadge(compact: true),
      ],
    );

    final meta = Text(
      [
        category,
        if (channel.number != null) 'Channel ${channel.number}',
      ].join('  ·  '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: AppColors.textSecondary,
      ),
    );

    final actions = Wrap(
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
          borderRadius: Radii.md,
          scale: 1.05,
          semanticLabel: isFavorite
              ? 'Remove from favourites'
              : 'Add to favourites',
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(Radii.md),
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(
              isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              size: 19,
              color: isFavorite
                  ? AppColors.primaryBright
                  : AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        status,
        const SizedBox(height: 10),
        Text(
          channel.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.displayLarge?.copyWith(
            fontSize: compact ? 29 : (large ? 44 : 38),
          ),
        ),
        const SizedBox(height: 8),
        meta,
        const SizedBox(height: 20),
        actions,
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.lg),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: compact
          ? Padding(
              padding: const EdgeInsets.all(Space.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 128, child: monitor),
                      const SizedBox(width: Space.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            status,
                            const SizedBox(height: 8),
                            Text(
                              channel.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.displaySmall?.copyWith(
                                fontSize: 23,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 6),
                            meta,
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.md),
                  actions,
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.xxl,
                Space.xl,
                Space.xxl,
                Space.xl,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1180),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      // Keep the monitor inside the card on short screens and
                      // let it grow on television-sized surfaces.
                      final monitorCap = large ? 460.0 : 360.0;
                      final monitorWidth = math.min(
                        monitorCap,
                        constraints.maxHeight * 1.6,
                      );
                      return Row(
                        children: [
                          Expanded(child: copy),
                          const SizedBox(width: Space.xl),
                          SizedBox(width: monitorWidth, child: monitor),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
    );
  }
}

/// A small code-built television: the channel's artwork on a screen, with a
/// thin bezel and a live channel strip. This is the hero's one rich moment.
class _ChannelMonitor extends StatelessWidget {
  const _ChannelMonitor({
    required this.channel,
    required this.category,
    required this.compact,
    this.large = false,
  });

  final Channel channel;
  final String category;
  final bool compact;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 10,
      child: Container(
        padding: EdgeInsets.all(compact ? 4 : (large ? 8 : 6)),
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: AppColors.borderStrong),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Radii.xs),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  color: AppColors.ink,
                  child: Stack(
                    children: [
                      Center(
                        child: ChannelLogo(
                          name: channel.name,
                          logoUrl: channel.logoUrl,
                          size: compact ? 46 : (large ? 150 : 118),
                          showPlate: channel.hasLogo,
                          lightPlate: true,
                        ),
                      ),
                      const Positioned(
                        top: 8,
                        left: 8,
                        child: LiveBadge(compact: true),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                height: compact ? 18 : 22,
                padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8),
                color: AppColors.surface,
                child: Row(
                  children: [
                    Text(
                      channel.number == null ? 'CH —' : 'CH ${channel.number}',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: compact ? 7.5 : 9,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.3,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (!compact) ...[
                      const Spacer(),
                      Flexible(
                        child: Text(
                          category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 0,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
