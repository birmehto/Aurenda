import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/navigation/playback_navigation.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_layout.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/brand_mark.dart';
import '../../../../core/widgets/category_strip.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../ads/presentation/inline_native_ad.dart';
import '../../../favorites/favorites_controller.dart';
import '../../../history/history_controller.dart';
import '../../../settings/application/settings_controller.dart';
import '../../application/catalog_providers.dart';
import '../../data/catalog_builder.dart';
import '../../domain/entities/catalog.dart';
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
          loading: () => _HomeSkeleton(layout: layout),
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
    final colors = context.colors;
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

    final heroResumeId = historyChannels.isNotEmpty
        ? historyChannels.first.id
        : null;
    final featured = historyChannels.isEmpty
        ? featuredBase
        : [
            historyChannels.first,
            ...featuredBase.where(
              (channel) => channel.id != historyChannels.first.id,
            ),
          ].take(featuredBase.length).toList(growable: false);

    // Avoid showing a lonely single-card "Continue watching" rail that repeats
    // the exact channel already highlighted in the hero directly above.
    final railHistory = historyChannels.length > 1
        ? historyChannels
        : const <Channel>[];

    final allCategories = ref.watch(catalogCategoriesProvider);
    final categoryRows = allCategories
        .where(
          (category) => (catalog.byCategory[category.id]?.length ?? 0) >= 3,
        )
        .take(layout.isCompact ? 4 : 6)
        .toList(growable: false);

    final railWidth = layout.isCompact
        ? 176.0
        : (layout.isTelevisionFriendly ? 248.0 : 212.0);
    final gutter = layout.gutter;

    final sections = <Widget>[
      Padding(
        padding: EdgeInsets.fromLTRB(gutter, Space.md, gutter, Space.md),
        child: _HomeHeader(catalog: catalog, layout: layout),
      ),
      FeaturedHero(
        channels: featured,
        catalog: catalog,
        reduceMotion: reduceMotion,
        isFavorite: (channel) => favorites.contains(channel.id),
        onToggleFavorite: (channel) =>
            ref.read(favoritesProvider.notifier).toggle(channel.id),
        onSelect: (channel) =>
            openChannel(context, ref, channel, featured, label: 'Featured'),
        onBrowseCategory: (category) =>
            _openLive(context, ref, categoryId: category.id),
        resumeChannelId: heroResumeId,
      ),
      const SizedBox(height: Space.lg),
      CategoryStrip(
        items: [
          for (final category in allCategories.take(layout.isCompact ? 10 : 14))
            CategoryStripItem(
              id: category.id,
              label: category.name,
              count: catalog.byCategory[category.id]?.length ?? 0,
            ),
        ],
        selectedId: null,
        onSelect: (id) => _openLive(context, ref, categoryId: id),
      ),
      const SizedBox(height: Space.xxl),
      if (railHistory.isNotEmpty) ...[
        ChannelRail(
          title: 'Continue watching',
          channels: railHistory,
          catalog: catalog,
          tileWidth: railWidth,
          showNumbers: showChannelNumbers,
          headerPadding: EdgeInsets.symmetric(horizontal: gutter),
          onSelect: (channel) => openChannel(
            context,
            ref,
            channel,
            railHistory,
            label: 'Recently watched',
          ),
        ),
        const SizedBox(height: Space.xxl),
      ],
      if (favoriteChannels.isNotEmpty) ...[
        ChannelRail(
          title: 'Saved channels',
          subtitle: '${favoriteChannels.length} saved',
          channels: favoriteChannels,
          catalog: catalog,
          tileWidth: railWidth,
          showNumbers: showChannelNumbers,
          headerPadding: EdgeInsets.symmetric(horizontal: gutter),
          onSelect: (channel) => openChannel(
            context,
            ref,
            channel,
            favoriteChannels,
            label: 'Saved',
          ),
          onSeeAll: () => context.goFavorites(),
        ),
        const SizedBox(height: Space.xxl),
      ],
    ];

    final footer = Padding(
      padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 0),
      child: InkWell(
        onTap: () => _openLive(context, ref),
        borderRadius: BorderRadius.circular(Radii.lg),
        child: Ink(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.lg,
            vertical: Space.md + 2,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(Radii.lg),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Browse all ${catalog.channels.length} channels',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: context.accentColor,
              ),
            ],
          ),
        ),
      ),
    );

    final adSlot = InlineNativeAd(
      placement: 'home_inline',
      padding: EdgeInsets.fromLTRB(gutter, 0, gutter, Space.xxl),
    );
    final trailingCount = categoryRows.length + 2; // rails + ad + footer

    return RefreshIndicator(
      color: context.accentColor,
      backgroundColor: colors.surface,
      onRefresh: () => ref.read(catalogProvider.notifier).refresh(),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: layout.maxContentWidth),
          child: ListView.builder(
            addAutomaticKeepAlives: false,
            scrollCacheExtent: const ScrollCacheExtent.pixels(640),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: Space.xxxl),
            itemCount: sections.length + trailingCount,
            itemBuilder: (context, index) {
              if (index < sections.length) return sections[index];
              final rel = index - sections.length;
              final adPos = categoryRows.length >= 2 ? 2 : categoryRows.length;
              if (rel == adPos) return adSlot;
              if (rel == trailingCount - 1) return footer;
              final catIdx = rel > adPos ? rel - 1 : rel;
              final category = categoryRows[catIdx];
              final channels = catalog.byCategory[category.id] ?? const [];
              return Padding(
                padding: const EdgeInsets.only(bottom: Space.xxl),
                child: RepaintBoundary(
                  child: ChannelRail(
                    title: category.name,
                    subtitle: '${channels.length} channels',
                    channels: channels,
                    catalog: catalog,
                    tileWidth: railWidth,
                    showNumbers: showChannelNumbers,
                    headerPadding: EdgeInsets.symmetric(horizontal: gutter),
                    onSelect: (channel) => openChannel(
                      context,
                      ref,
                      channel,
                      channels,
                      label: category.name,
                    ),
                    onSeeAll: () =>
                        _openLive(context, ref, categoryId: category.id),
                  ),
                ),
              );
            },
          ),
        ),
      ),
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
    final colors = context.colors;
    final meta = catalog.session.isDemo
        ? 'Demo · ${catalog.channels.length}'
        : '${catalog.channels.length} live';

    return Row(
      children: [
        const BrandMark(size: 26),
        const Spacer(),
        if (!layout.isCompact) ...[
          const _LiveClock(),
          const SizedBox(width: Space.lg),
        ],
        Text(
          meta,
          maxLines: 1,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: colors.textMuted,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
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
      if (mounted && TickerMode.valuesOf(context).enabled) {
        setState(() => _now = DateTime.now());
      }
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
        color: context.colors.textMuted,
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton({required this.layout});

  final AppLayout layout;

  @override
  Widget build(BuildContext context) {
    final gutter = layout.gutter;
    final railWidth = layout.isCompact
        ? 176.0
        : (layout.isTelevisionFriendly ? 248.0 : 212.0);
    return SkeletonShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(gutter, Space.md, gutter, Space.xxl),
        children: [
          const Row(
            children: [
              SkeletonBox(width: 26, height: 26, radius: Radii.xs),
              SizedBox(width: Space.sm),
              SkeletonBox(width: 66, height: 20, radius: Radii.xs),
              Spacer(),
              SkeletonBox(width: 64, height: 14, radius: Radii.xs),
            ],
          ),
          const SizedBox(height: Space.lg),
          SkeletonBox(height: layout.isCompact ? 228 : 264, radius: Radii.lg),
          const SizedBox(height: Space.md),
          const Row(
            children: [
              SkeletonBox(width: 24, height: 4, radius: Radii.pill),
              SizedBox(width: 6),
              SkeletonBox(width: 6, height: 4, radius: Radii.pill),
              SizedBox(width: 6),
              SkeletonBox(width: 6, height: 4, radius: Radii.pill),
              SizedBox(width: 6),
              SkeletonBox(width: 6, height: 4, radius: Radii.pill),
            ],
          ),
          const SizedBox(height: Space.lg),
          const Row(
            children: [
              SkeletonBox(width: 72, height: 18, radius: Radii.xs),
              SizedBox(width: Space.lg),
              SkeletonBox(width: 68, height: 18, radius: Radii.xs),
              SizedBox(width: Space.lg),
              SkeletonBox(width: 82, height: 18, radius: Radii.xs),
              SizedBox(width: Space.lg),
              SkeletonBox(width: 58, height: 18, radius: Radii.xs),
            ],
          ),
          const SizedBox(height: Space.xxl),
          const SkeletonBox(width: 152, height: 18, radius: Radii.xs),
          const SizedBox(height: Space.md),
          ChannelRailSkeleton(
            tileWidth: railWidth,
            count: layout.isCompact ? 3 : 5,
          ),
          const SizedBox(height: Space.xxl),
          const SkeletonBox(width: 120, height: 18, radius: Radii.xs),
          const SizedBox(height: Space.md),
          ChannelRailSkeleton(
            tileWidth: railWidth,
            count: layout.isCompact ? 3 : 5,
          ),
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
        : 'Could not load your channels right now.';
    return Center(
      child: ErrorState(
        title: 'Channel library unavailable',
        message: message
            .replaceFirst('Exception: ', '')
            .replaceFirst('ApiException', '')
            .trim(),
        onRetry: onRetry,
      ),
    );
  }
}
