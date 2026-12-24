import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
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
    if (oldWidget.channels.length == widget.channels.length) return;
    if (widget.channels.isEmpty) {
      _index = 0;
      return;
    }
    _index = _index.clamp(0, widget.channels.length - 1);
    final target = _index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pageController.hasClients) return;
      if (_pageController.page?.round() == target) return;
      _pageController.jumpToPage(target);
    });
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
    final gutter = layout.gutter;
    // Account for the slide's horizontal page gutter, the 1px hero border and
    // its inner padding. The identity tile occupies the top-right corner.
    const inset = Space.lg;
    const logoReserve = 90.0;
    final innerWidth = math.max(1.0, width - gutter * 2 - 2 - inset * 2);
    final textWidth = math.max(1.0, innerWidth - logoReserve);
    final titleStyle = theme.textTheme.displayLarge!.copyWith(
      fontSize: 25,
      height: 1.05,
      letterSpacing: -0.9,
    );
    final statusStyle = theme.textTheme.labelMedium!;
    final statusHeight = math.max(
      22.0,
      scaler.scale(statusStyle.fontSize!) * (statusStyle.height ?? 1.2) + 10,
    );
    final metaStyle = theme.textTheme.labelMedium!;
    final metaHeight =
        scaler.scale(metaStyle.fontSize!) * (metaStyle.height ?? 1.2);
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
    // The compact action row can wrap at narrow widths or large text scales.
    final actionLabel = TextPainter(
      text: TextSpan(
        text: 'Watch live',
        style: theme.textTheme.labelLarge!.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      maxLines: 1,
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    final watchWidth = Space.lg * 2 + 18 + 8 + actionLabel.width + 2;
    final buttonHeight = math.max(18.0, actionLabel.height) + 30;
    final singleRowHeight = math.max(buttonHeight, 46.0);
    final actionsHeight = watchWidth + 10 + 46 <= innerWidth
        ? singleRowHeight
        : buttonHeight + 10 + 46;
    return (inset +
            statusHeight +
            12 +
            titleHeight +
            8 +
            metaHeight +
            14 +
            actionsHeight +
            inset +
            // A few pixels of breathing room absorb font-metric rounding in
            // the measured title so the slide never trips a flex overflow.
            10)
        .ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.channels.isEmpty) return const SizedBox.shrink();
    final layout = AppLayout.of(context);
    final height = layout.isCompact
        ? _heightFor(context, layout)
        : math.min(layout.heroHeight, 340.0);
    final gutter = layout.gutter;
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
                  left: gutter + Radii.xl,
                  right: gutter + Radii.xl,
                  bottom: 10,
                  child: IgnorePointer(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(Radii.pill),
                      child: _HeroProgress(
                        index: _index,
                        count: widget.channels.length,
                      ),
                    ),
                  ),
                ),
              if (widget.channels.length > 1 && !layout.isCompact)
                Positioned(
                  top: 14,
                  right: gutter + 14,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.background.withValues(alpha: 0.66),
                      borderRadius: BorderRadius.circular(Radii.pill),
                      border: Border.all(color: AppColors.borderStrong),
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
      height: 3,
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
                    gradient: AppPaletteTheme.of(context).signalGradient,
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
    final appPalette = AppPaletteTheme.of(context);
    final large = AppLayout.of(context).isTelevisionFriendly;
    final category = catalog.categoryName(channel.categoryId);
    final palette = ChannelIdentity.palette(channel.name);
    final settle = 1 - parallax.abs();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.xl),
        border: Border.all(color: AppColors.borderStrong),
        boxShadow: const [
          BoxShadow(
            color: Color(0x80000000),
            blurRadius: 42,
            offset: Offset(0, 20),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.xl),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Atmospheric backdrop tinted by the channel identity and the
            // active theme accent.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(-0.9 + parallax * 0.14, -1),
                  end: Alignment(1, 0.9),
                  colors: [
                    Color.lerp(AppColors.surfaceElevated, palette[0], 0.42)!,
                    Color.lerp(AppColors.surface, palette[0], 0.48)!,
                    Color.lerp(appPalette.primaryDeep, palette[0], 0.30)!,
                  ],
                ),
              ),
            ),
            // Soft channel-tinted glow behind the broadcast monitor.
            Positioned(
              right: compact ? -110 : -60,
              top: compact ? -120 : -100,
              bottom: compact ? null : -100,
              width: compact ? 300 : 480,
              height: compact ? 300 : null,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        palette[1].withValues(alpha: 0.22),
                        palette[1].withValues(alpha: 0.05),
                        Colors.transparent,
                      ],
                      stops: const [0, 0.45, 1],
                    ),
                  ),
                ),
              ),
            ),
            // Darkening veil keeps the left-hand copy crisp over the gradient.
            if (!compact)
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Color(0x8C060A11),
                          Color(0x52060A11),
                          Colors.transparent,
                        ],
                        stops: [0, 0.45, 0.85],
                      ),
                    ),
                  ),
                ),
              ),
            // Subtle top specular highlight.
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 1,
              child: ColoredBox(color: Color(0x24FFFFFF)),
            ),
            // Broadcast monitor / channel identity.
            if (compact)
              Positioned(
                top: 16,
                right: 14,
                child: Transform.translate(
                  offset: Offset(-parallax * 12, 0),
                  child: Transform.scale(
                    scale: 1 + settle * 0.02,
                    child: ChannelLogo(
                      name: channel.name,
                      logoUrl: channel.logoUrl,
                      size: 70,
                      showPlate: channel.hasLogo,
                      lightPlate: true,
                    ),
                  ),
                ),
              )
            else
              Positioned(
                top: 0,
                bottom: 0,
                right: large ? 72 : 56,
                child: Center(
                  child: Transform.translate(
                    offset: Offset(-parallax * 24, 0),
                    child: Transform.scale(
                      scale: 1 + settle * 0.02,
                      child: _HeroMonitor(
                        channel: channel,
                        palette: palette,
                        accent: appPalette.primaryBright,
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                compact ? Space.lg : Space.xxl,
                compact ? Space.lg : Space.xl,
                compact ? Space.lg : Space.xxl,
                compact ? Space.lg : Space.xl,
              ),
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: compact ? 1.4 : 1.25,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(right: compact ? 90 : 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _HeroStatusPill(resume: isResume),
                          const SizedBox(height: 12),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 620),
                            child: Text(
                              channel.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.displayLarge?.copyWith(
                                fontSize: compact ? 25 : (large ? 44 : 40),
                                height: compact ? 1.05 : 1.04,
                                letterSpacing: compact ? -0.9 : -1.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (compact)
                            Text(
                              [
                                category,
                                if (channel.number != null)
                                  'Channel ${channel.number}',
                              ].join('  ·  '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 11,
                                letterSpacing: 0.45,
                                color: AppColors.textSecondary,
                              ),
                            )
                          else
                            Wrap(
                              spacing: Space.sm,
                              runSpacing: Space.sm,
                              children: [
                                _HeroMetaChip(
                                  icon: Icons.category_outlined,
                                  label: category,
                                ),
                                if (channel.number != null)
                                  _HeroMetaChip(
                                    icon: Icons.tag_rounded,
                                    label: 'Channel ${channel.number}',
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    SizedBox(height: compact ? 14 : 18),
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
                            icon: Icons.grid_view_rounded,
                            primary: false,
                            onPressed: onBrowseCategory,
                          ),
                        Tooltip(
                          message: isFavorite
                              ? 'Remove from favourites'
                              : 'Add to favourites',
                          child: FocusableCard(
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
                                color: AppColors.ink.withValues(alpha: 0.42),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isFavorite
                                      ? appPalette.primaryBright.withValues(
                                          alpha: 0.55,
                                        )
                                      : AppColors.borderStrong,
                                ),
                              ),
                              child: Icon(
                                isFavorite
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 19,
                                color: isFavorite
                                    ? appPalette.primaryBright
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroStatusPill extends StatelessWidget {
  const _HeroStatusPill({required this.resume});

  final bool resume;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.38),
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const LiveBadge(compact: true),
          const SizedBox(width: 7),
          Container(
            width: 1,
            height: 10,
            color: Colors.white.withValues(alpha: 0.18),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              resume ? 'Continue watching' : 'On now',
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
                height: 1.1,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetaChip extends StatelessWidget {
  const _HeroMetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.15,
              height: 1.15,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// A glass broadcast monitor framed by signal rings for the hero artwork.
class _HeroMonitor extends StatelessWidget {
  const _HeroMonitor({
    required this.channel,
    required this.palette,
    required this.accent,
  });

  final Channel channel;
  final List<Color> palette;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    const size = 150.0;
    final framed = size * 1.72;
    return SizedBox(
      width: framed,
      height: framed,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final ring in const [1.72, 1.38, 1.08])
            Container(
              width: size * ring,
              height: size * ring,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(
                    alpha: ring == 1.08 ? 0.11 : 0.055,
                  ),
                ),
              ),
            ),
          Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.surfaceHighest.withValues(alpha: 0.88),
                  AppColors.ink.withValues(alpha: 0.88),
                ],
              ),
              borderRadius: BorderRadius.circular(36),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.48),
                  blurRadius: 34,
                  offset: const Offset(0, 16),
                ),
                BoxShadow(
                  color: palette[1].withValues(alpha: 0.18),
                  blurRadius: 42,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Center(
              child: ChannelLogo(
                name: channel.name,
                logoUrl: channel.logoUrl,
                size: 100,
                showPlate: channel.hasLogo,
                lightPlate: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
