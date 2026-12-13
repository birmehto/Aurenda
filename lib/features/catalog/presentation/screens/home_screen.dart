import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/navigation/playback_navigation.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_layout.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/appear.dart';
import '../../../../core/widgets/brand_mark.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../data/catalog_builder.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/channel.dart';
import '../widgets/channel_rail.dart';
import '../widgets/featured_hero.dart';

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
    final settings = ref.watch(settingsProvider);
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

    return RefreshIndicator(
      color: AppColors.primaryBright,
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
                child: _HomeHeader(catalog: catalog, layout: layout),
              ),
              Appear(
                child: FeaturedHero(
                  channels: featured,
                  catalog: catalog,
                  reduceMotion: settings.reduceMotion,
                  isFavorite: (channel) => favorites.contains(channel.id),
                  onToggleFavorite: (channel) =>
                      ref.read(favoritesProvider.notifier).toggle(channel.id),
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
                ),
              ),
              const SizedBox(height: Space.xl),
              Appear(
                delay: const Duration(milliseconds: 80),
                child: _CategoryChips(
                  categories: allCategories
                      .take(layout.isCompact ? 10 : 14)
                      .toList(growable: false),
                  catalog: catalog,
                  onSelect: (category) =>
                      _openLive(context, ref, categoryId: category.id),
                ),
              ),
              const SizedBox(height: Space.xxl),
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
                      showNumbers: settings.showChannelNumbers,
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
              if (historyChannels.isNotEmpty) const SizedBox(height: Space.xxl),
              Appear(
                delay: const Duration(milliseconds: 140),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: gutter),
                  child: favoriteChannels.isEmpty
                      ? _FavoritesPrompt(
                          onBrowse: () => _openLive(context, ref),
                        )
                      : ChannelRail(
                          title: 'Your favourites',
                          subtitle: '${favoriteChannels.length} saved',
                          channels: favoriteChannels,
                          catalog: catalog,
                          tileWidth: railWidth,
                          showNumbers: settings.showChannelNumbers,
                          onSelect: (channel) => openChannel(
                            context,
                            ref,
                            channel,
                            favoriteChannels,
                            label: 'Favourites',
                          ),
                          onSeeAll: () => context.go('/favorites'),
                        ),
                ),
              ),
              const SizedBox(height: Space.xxl),
              for (final category in categoryRows) ...[
                Appear(
                  delay: const Duration(milliseconds: 180),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: gutter),
                    child: ChannelRail(
                      title: category.name,
                      subtitle:
                          '${catalog.byCategory[category.id]?.length ?? 0} channels',
                      channels: catalog.byCategory[category.id] ?? const [],
                      catalog: catalog,
                      tileWidth: railWidth,
                      showNumbers: settings.showChannelNumbers,
                      onSelect: (channel) => openChannel(
                        context,
                        ref,
                        channel,
                        catalog.byCategory[category.id] ?? const [],
                        label: category.name,
                      ),
                      onSeeAll: () =>
                          _openLive(context, ref, categoryId: category.id),
                    ),
                  ),
                ),
                const SizedBox(height: Space.xxl),
              ],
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
              const SizedBox(height: Space.xxl),
              Center(
                child: Text(
                  '${catalog.channels.length} channels  ·  ${catalog.populatedCategories.length} categories',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textFaint),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _openLive(BuildContext context, WidgetRef ref, {String? categoryId}) {
  ref.read(liveCategoryFilterProvider.notifier).select(categoryId);
  context.go('/live');
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.categories,
    required this.catalog,
    required this.onSelect,
  });

  final List<Category> categories;
  final Catalog catalog;
  final ValueChanged<Category> onSelect;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();
    return Container(
      height: 36,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Colors.white, Colors.white, Colors.transparent],
          stops: [0, 0.94, 1],
        ).createShader(bounds),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: EdgeInsets.symmetric(
            horizontal: AppLayout.of(context).gutter,
          ),
          itemCount: categories.length,
          separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
          itemBuilder: (context, index) {
            final category = categories[index];
            final count = catalog.byCategory[category.id]?.length ?? 0;
            return FocusableCard(
              onSelect: () => onSelect(category),
              borderRadius: Radii.sm,
              scale: 1.03,
              showIdleBorder: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      category.name,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$count',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        fontFeatures: [FontFeature.tabularFigures()],
                        color: AppColors.textFaint,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.catalog, required this.layout});

  final Catalog catalog;
  final AppLayout layout;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const BrandMark(),
        if (catalog.session.isDemo) ...[
          const SizedBox(width: 12),
          FocusableCard(
            onSelect: () => context.go('/settings'),
            borderRadius: Radii.sm,
            scale: 1.03,
            semanticLabel: 'Demo library, open settings',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(Radii.sm),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'Demo',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            ),
          ),
        ],
        const Spacer(),
        if (!layout.isCompact) ...[
          const _LiveClock(),
          const SizedBox(width: Space.lg),
        ],
        FocusIconButton(
          icon: Icons.search_rounded,
          tooltip: 'Search channels',
          onPressed: () => context.go('/search'),
        ),
        const SizedBox(width: Space.sm),
        FocusIconButton(
          icon: Icons.settings_outlined,
          tooltip: 'Settings',
          onPressed: () => context.go('/settings'),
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 640;
        final copy = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(
                Icons.favorite_border_rounded,
                color: AppColors.primaryBright,
                size: 19,
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Save channels as you browse',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Your favourites stay on this device and stay one tap away.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        );

        final action = TextButton(
          onPressed: onBrowse,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Browse live TV'),
              SizedBox(width: 2),
              Icon(Icons.chevron_right_rounded, size: 17),
            ],
          ),
        );

        return Container(
          padding: const EdgeInsets.symmetric(vertical: Space.md),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    copy,
                    const SizedBox(height: Space.sm),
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
    return Container(
      padding: const EdgeInsets.all(Space.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'All channels',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  '${catalog.channels.length} channels across ${catalog.populatedCategories.length} categories.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.lg),
          AppButton(
            label: 'Open Live TV',
            icon: Icons.live_tv_rounded,
            primary: false,
            onPressed: onBrowse,
          ),
        ],
      ),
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
