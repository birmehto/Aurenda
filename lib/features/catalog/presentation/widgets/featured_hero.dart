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

/// Atmospheric, edge-to-edge editorial spotlight modeled after flagship TV
/// apps (Apple TV / Plex / Spotify).
///
/// The background gently bleeds the featured channel's identity hue into the
/// cinema canvas with zero wireframe card border, paired with a generous
/// channel artwork stage and one crisp primary CTA.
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
    if (widget.reduceMotion) {
      _pageController.jumpToPage(target);
    } else {
      _pageController.animateToPage(
        target,
        duration: Motion.base,
        curve: Motion.curve,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.channels.isEmpty) return const SizedBox.shrink();
    final layout = AppLayout.of(context);
    final colors = context.colors;
    final isDark = context.brightness == Brightness.dark;
    final accent = context.accentColor;
    final gutter = layout.gutter;
    final height = layout.isCompact
        ? 216.0
        : (layout.isTelevisionFriendly ? 292.0 : 256.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: height,
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.channels.length,
            onPageChanged: (index) => setState(() => _index = index),
            itemBuilder: (context, index) {
              final channel = widget.channels[index];
              final isResume = channel.id == widget.resumeChannelId;
              final category = widget.catalog.categoryName(channel.categoryId);
              final saved = widget.isFavorite(channel);
              final identity = ChannelIdentity.palette(channel.name);
              final heroWash = isDark
                  ? Color.lerp(colors.background, identity[0], 0.90)!
                  : Color.lerp(colors.surface, identity[1], 0.16)!;
              final artTint = isDark
                  ? Color.lerp(identity[0], Colors.black, 0.18)!
                  : Colors.white;
              final stageW = layout.isCompact ? 116.0 : 196.0;
              final stageH = stageW * 9 / 16;

              return Padding(
                padding: EdgeInsets.symmetric(horizontal: gutter),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.lg),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: heroWash,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          heroWash,
                          isDark
                              ? Color.lerp(
                                  colors.background,
                                  identity[1],
                                  0.18,
                                )!
                              : Color.lerp(colors.surface, identity[1], 0.24)!,
                        ],
                      ),
                      boxShadow: isDark
                          ? null
                          : [
                              BoxShadow(
                                color: identity[0].withValues(alpha: 0.10),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(
                        layout.isCompact ? Space.xl : Space.xxxl,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const LiveBadge(compact: true),
                                    const SizedBox(width: Space.sm),
                                    Flexible(
                                      child: Text(
                                        isResume
                                            ? 'Continue watching'
                                            : 'Featured',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: colors.textSecondary,
                                              fontWeight: FontWeight.w500,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: Space.sm + 2),
                                Text(
                                  channel.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .displaySmall
                                      ?.copyWith(
                                        fontSize: layout.isCompact ? 24 : 32,
                                        height: 1.08,
                                      ),
                                ),
                                const SizedBox(height: Space.xs + 2),
                                Text(
                                  [
                                    category,
                                    if (channel.number != null)
                                      'CH ${channel.number}',
                                  ].join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: colors.textSecondary,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                                const SizedBox(height: Space.xl),
                                Wrap(
                                  spacing: Space.sm,
                                  runSpacing: Space.sm,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    AppButton(
                                      label: 'Watch live',
                                      icon: Icons.play_arrow_rounded,
                                      onPressed: () => widget.onSelect(channel),
                                    ),
                                    if (!layout.isCompact)
                                      AppButton(
                                        label: 'Browse $category',
                                        primary: false,
                                        onPressed: () =>
                                            widget.onBrowseCategory(
                                              widget.catalog.categoryById(
                                                    channel.categoryId,
                                                  ) ??
                                                  Category(
                                                    id: channel.categoryId,
                                                    name: category,
                                                  ),
                                            ),
                                      ),
                                    FocusIconButton(
                                      icon: saved
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                      tooltip: saved
                                          ? 'Remove from saved'
                                          : 'Save channel',
                                      iconColor: saved
                                          ? accent
                                          : colors.textPrimary,
                                      backgroundColor: isDark
                                          ? Colors.white.withValues(alpha: 0.10)
                                          : Colors.black.withValues(
                                              alpha: 0.06,
                                            ),
                                      borderColor: Colors.transparent,
                                      size: 46,
                                      onPressed: () =>
                                          widget.onToggleFavorite(channel),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: Space.lg),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(Radii.md),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: isDark ? 0.34 : 0.12,
                                  ),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: ChannelLogo(
                              name: channel.name,
                              logoUrl: channel.logoUrl,
                              width: stageW,
                              height: stageH,
                              borderRadius: Radii.md,
                              showPlate: channel.hasLogo,
                              stageTint: artTint,
                              imagePaddingFactor: 0.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (widget.channels.length > 1)
          Padding(
            padding: EdgeInsets.fromLTRB(gutter, Space.md, gutter, 0),
            child: Row(
              children: [
                for (var i = 0; i < widget.channels.length; i++) ...[
                  GestureDetector(
                    onTap: () => _pageController.animateToPage(
                      i,
                      duration: widget.reduceMotion
                          ? Duration.zero
                          : Motion.base,
                      curve: Motion.curve,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: AnimatedContainer(
                        duration: widget.reduceMotion
                            ? Duration.zero
                            : Motion.fast,
                        width: i == _index ? 22 : 6,
                        height: 4,
                        decoration: BoxDecoration(
                          color: i == _index
                              ? accent
                              : (isDark
                                    ? Colors.white.withValues(alpha: 0.22)
                                    : Colors.black.withValues(alpha: 0.18)),
                          borderRadius: BorderRadius.circular(Radii.pill),
                        ),
                      ),
                    ),
                  ),
                  if (i < widget.channels.length - 1) const SizedBox(width: 6),
                ],
                const Spacer(),
                if (!layout.isCompact) ...[
                  FocusIconButton(
                    icon: Icons.chevron_left_rounded,
                    tooltip: 'Previous featured channel',
                    size: 32,
                    dense: true,
                    onPressed: () => _step(-1),
                  ),
                  Text(
                    '${_index + 1} / ${widget.channels.length}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  FocusIconButton(
                    icon: Icons.chevron_right_rounded,
                    tooltip: 'Next featured channel',
                    size: 32,
                    dense: true,
                    onPressed: () => _step(1),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
