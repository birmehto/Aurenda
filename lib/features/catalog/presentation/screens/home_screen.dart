import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../favorites/favorites_controller.dart';
import '../../../history/history_controller.dart';
import '../../../settings/application/settings_controller.dart';
import '../../application/catalog_providers.dart';
import '../../../../core/navigation/playback_navigation.dart';
import '../../../../core/theme/app_animator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_layout.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/appear.dart';
import '../../../../core/widgets/brand_mark.dart';
import '../../../../core/widgets/category_strip.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../ads/presentation/ad_banner.dart';
import '../../data/catalog_builder.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/channel.dart';
import '../widgets/channel_rail.dart';
import '../widgets/featured_hero.dart';
import '../../../../core/routes/app_routes.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogState = ref.watch(catalogProvider);
    final layout = AppLayout.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: catalogState.when(
          loading: () => const _HomeSkeleton(),
          error: (error, _) => _HomeError(
            error: error,
            onRetry: () => ref.read(catalogProvider.notifier).refresh(),
          ),
          data: (catalog) => _HomeContent(catalog: catalog, layout: layout),
        ),
      ),
    );
  }
}

class _HomeContent extends ConsumerWidget {
  const _HomeContent({required this.catalog, required this.layout});

  final Catalog catalog;
  final AppLayout layout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (reduceMotion, showChannelNumbers) = ref.watch(
      settingsProvider.select(
        (settings) => (settings.reduceMotion, settings.showChannelNumbers),
      ),
    );
    final favorites = ref.watch(favoritesProvider);
    final historyIds = ref.watch(historyProvider);

    final featuredBase = featuredChannels(
      catalog,
      limit: layout.isCompact ? 4 : 5,
    );
    final favoriteChannels = [
      for (final id in favorites) catalog.channelById(id),
    ].whereType<Channel>().toList(growable: false);
    final historyChannels = [
      for (final id in historyIds) catalog.channelById(id),
    ].whereType<Channel>().toList(growable: false);

    final featured = historyChannels.isEmpty
        ? featuredBase
        : [
            historyChannels.first,
            ...featuredBase.where(
              (channel) => channel.id != historyChannels.first.id,
            ),
          ].take(featuredBase.length).toList(growable: false);
    final allCategories = categoriesFor(catalog);
    final categoryRows = allCategories
        .where(
          (category) => (catalog.byCategory[category.id]?.length ?? 0) >= 3,
        )
        .take(layout.isCompact ? 4 : 6)
        .toList(growable: false);

    final railWidth = layout.isCompact
        ? 184.0
        : (layout.isTelevisionFriendly ? 260.0 : 232.0);
    final gutter = layout.gutter;

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            color: AppPaletteTheme.of(context).primaryBright,
            backgroundColor: AppColors.surfaceElevated,
            onRefresh: () => ref.read(catalogProvider.notifier).refresh(),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: layout.maxContentWidth),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.only(bottom: Space.huge),
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        gutter,
                        Space.md,
                        gutter,
                        Space.lg,
                      ),
                      child: _HomeHeader(
                        catalog: catalog,
                        layout: layout,
                      ).appFadeIn(),
                    ),
                    FeaturedHero(
                      channels: featured,
                      catalog: catalog,
                      reduceMotion: reduceMotion,
                      isFavorite: (channel) => favorites.contains(channel.id),
                      onToggleFavorite: (channel) => ref
                          .read(favoritesProvider.notifier)
                          .toggle(channel.id),
                      onSelect: (channel) => openChannel(
                        context,
                        ref,
                        channel,
                        featured,
                        label: 'Featured',
                      ),
                      onBrowseCategory: (category) =>
                          _openLive(context, ref, categoryId: category.id),
                      resumeChannelId: historyChannels.isNotEmpty
                          ? historyChannels.first.id
                          : null,
                    ).appHeroReveal(delay: const Duration(milliseconds: 50)),
                    const SizedBox(height: Space.lg),
                    Appear(
                      delay: const Duration(milliseconds: 80),
                      child: CategoryStrip(
                        items: [
                          for (final category in allCategories.take(
                            layout.isCompact ? 10 : 14,
                          ))
                            CategoryStripItem(
                              id: category.id,
                              label: category.name,
                              count:
                                  catalog.byCategory[category.id]?.length ?? 0,
                            ),
                        ],
                        selectedId: null,
                        onSelect: (id) =>
                            _openLive(context, ref, categoryId: id),
                      ),
                    ),
                    const SizedBox(height: Space.xl),
                    if (historyChannels.isNotEmpty)
                      Appear(
                        delay: const Duration(milliseconds: 110),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: gutter),
                          child: ChannelRail(
                            title: 'Continue watching',
                            channels: historyChannels,
                            catalog: catalog,
                            tileWidth: railWidth,
                            showNumbers: showChannelNumbers,
                            onSelect: (channel) => openChannel(
                              context,
                              ref,
                              channel,
                              historyChannels,
                              label: 'Recently watched',
                            ),
                          ),
                        ),
                      ),
                    if (historyChannels.isNotEmpty)
                      SizedBox(height: layout.isCompact ? Space.xl : Space.xxl),
                    if (favoriteChannels.isNotEmpty) ...[
                      Appear(
                        delay: const Duration(milliseconds: 140),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: gutter),
                          child: ChannelRail(
                            title: 'Your favourites',
                            subtitle: '${favoriteChannels.length} saved',
                            channels: favoriteChannels,
                            catalog: catalog,
                            tileWidth: railWidth,
                            showNumbers: showChannelNumbers,
                            onSelect: (channel) => openChannel(
                              context,
                              ref,
                              channel,
                              favoriteChannels,
                              label: 'Favourites',
                            ),
                            onSeeAll: () => context.goFavorites(),
                          ),
                        ),
                      ),
                      SizedBox(height: layout.isCompact ? Space.xl : Space.xxl),
                    ],
                    for (final category in categoryRows) ...[
                      Appear(
                        delay: const Duration(milliseconds: 180),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: gutter),
                          child: ChannelRail(
                            title: category.name,
                            subtitle:
                                '${catalog.byCategory[category.id]?.length ?? 0} channels',
                            channels:
                                catalog.byCategory[category.id] ?? const [],
                            catalog: catalog,
                            tileWidth: railWidth,
                            showNumbers: showChannelNumbers,
                            onSelect: (channel) => openChannel(
                              context,
                              ref,
                              channel,
                              catalog.byCategory[category.id] ?? const [],
                              label: category.name,
                            ),
                            onSeeAll: () => _openLive(
                              context,
                              ref,
                              categoryId: category.id,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: layout.isCompact ? Space.xl : Space.xxl),
                    ],
                    if (favoriteChannels.isEmpty)
                      Appear(
                        delay: const Duration(milliseconds: 200),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: gutter),
                          child: _FavoritesPrompt(
                            onBrowse: () => _openLive(context, ref),
                          ),
                        ),
                      ),
                    if (favoriteChannels.isEmpty)
                      SizedBox(height: layout.isCompact ? Space.xl : Space.xxl),
                    Appear(
                      delay: const Duration(milliseconds: 220),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: gutter),
                        child: _BrowseAllBanner(
                          catalog: catalog,
                          onBrowse: () => _openLive(context, ref),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const AdBanner(placement: 'home'),
      ],
    );
  }
}

void _openLive(BuildContext context, WidgetRef ref, {String? categoryId}) {
  ref.read(liveCategoryFilterProvider.notifier).select(categoryId);
  context.goLive();
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.catalog, required this.layout});

  final Catalog catalog;
  final AppLayout layout;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: const BrandMark(),
                ),
              ),
              if (catalog.session.isDemo) ...[
                const SizedBox(width: 12),
                FocusableCard(
                  onSelect: () => context.goSettings(),
                  borderRadius: Radii.sm,
                  scale: 1.03,
                  semanticLabel: 'Demo library, open settings',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceHigh,
                      borderRadius: BorderRadius.circular(Radii.sm),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      'Demo',
                      maxLines: 1,
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (!layout.isCompact) ...[
          const _LiveClock(),
          const SizedBox(width: Space.lg),
        ],
        FocusIconButton(
          icon: Icons.search_rounded,
          tooltip: 'Search channels',
          onPressed: () => context.goSearch(),
        ),
        const SizedBox(width: Space.sm),
        FocusIconButton(
          icon: Icons.settings_outlined,
          tooltip: 'Settings',
          onPressed: () => context.goSettings(),
        ),
      ],
    );
  }
}

class _LiveClock extends StatefulWidget {
  const _LiveClock();

  @override
  State<_LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends State<_LiveClock> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String get _time {
    final hour = _now.hour.toString().padLeft(2, '0');
    final minute = _now.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _time,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
        color: AppColors.textMuted,
      ),
    );
  }
}

class _FavoritesPrompt extends StatelessWidget {
  const _FavoritesPrompt({required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPaletteTheme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 560;
        final copy = Row(
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(Radii.md),
                border: Border.all(
                  color: palette.primary.withValues(alpha: 0.26),
                ),
              ),
              child: Icon(
                Icons.favorite_border_rounded,
                color: palette.primaryBright,
                size: 19,
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('No favourites yet', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    'Tap the heart on any channel to keep it one tap away.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        );

        final action = AppButton(
          label: 'Browse live TV',
          icon: Icons.live_tv_rounded,
          primary: false,
          onPressed: onBrowse,
        );

        return Container(
          padding: EdgeInsets.all(compact ? Space.md : Space.lg),
          decoration: BoxDecoration(
            gradient: AppColors.panelGradient,
            borderRadius: BorderRadius.circular(Radii.lg),
            border: Border.all(color: AppColors.border),
            boxShadow: Elevation.card,
          ),
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    copy,
                    const SizedBox(height: Space.md),
                    action,
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: copy),
                    const SizedBox(width: Space.lg),
                    action,
                  ],
                ),
        );
      },
    );
  }
}

class _BrowseAllBanner extends StatelessWidget {
  const _BrowseAllBanner({required this.catalog, required this.onBrowse});

  final Catalog catalog;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final palette = AppPaletteTheme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final stack = constraints.maxWidth < 480;
        final copy = Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: palette.buttonGradient,
                borderRadius: BorderRadius.circular(Radii.md),
                boxShadow: [
                  BoxShadow(
                    color: palette.button.withValues(alpha: 0.30),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                Icons.live_tv_rounded,
                size: 20,
                color: palette.onButton,
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Browse all channels',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${catalog.channels.length} channels across ${catalog.populatedCategories.length} categories.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        );
        final action = AppButton(
          label: 'Open Live TV',
          icon: Icons.play_arrow_rounded,
          onPressed: onBrowse,
        );
        return Container(
          padding: EdgeInsets.all(stack ? Space.lg : Space.xl),
          decoration: BoxDecoration(
            gradient: AppColors.panelGradientRaised,
            borderRadius: BorderRadius.circular(Radii.lg),
            border: Border.all(color: AppColors.borderStrong),
            boxShadow: const [
              BoxShadow(
                color: Color(0x4D000000),
                blurRadius: 26,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: stack
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    copy,
                    const SizedBox(height: Space.lg),
                    action,
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: copy),
                    const SizedBox(width: Space.lg),
                    action,
                  ],
                ),
        );
      },
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    return Shimmer(
      child: ListView(
        padding: EdgeInsets.fromLTRB(layout.gutter, Space.lg, layout.gutter, 0),
        children: [
          Row(
            children: [
              const SkeletonBox(width: 100, height: 32, radius: Radii.sm),
              const Spacer(),
              SkeletonBox(width: 80, height: 20, radius: Radii.sm),
              const SizedBox(width: 12),
              SkeletonBox(width: 40, height: 40, radius: Radii.md),
            ],
          ),
          const SizedBox(height: Space.xl),
          SkeletonBox(height: layout.heroHeight, radius: Radii.lg),
          const SizedBox(height: Space.xxl),
          const SkeletonBox(width: 180, height: 22),
          const SizedBox(height: Space.lg),
          const ChannelRailSkeleton(tileWidth: 232),
          const SizedBox(height: Space.xxl),
          const SkeletonBox(width: 140, height: 22),
          const SizedBox(height: Space.lg),
          const ChannelRailSkeleton(tileWidth: 232),
        ],
      ),
    );
  }
}

class _HomeError extends StatelessWidget {
  const _HomeError({required this.error, required this.onRetry});

  final Object error;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final message = error is Exception
        ? '$error'
        : 'Something went wrong while loading your channels.';
    return Center(
      child: ErrorState(
        title: 'We could not load your library',
        message: message
            .replaceFirst('Exception: ', '')
            .replaceFirst('ApiException', '')
            .trim(),
        onRetry: onRetry,
      ),
    );
  }
}
