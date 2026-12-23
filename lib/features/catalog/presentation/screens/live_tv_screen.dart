import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_layout.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/category_strip.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../../../core/widgets/page_header.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../ads/presentation/ad_banner.dart';
import '../../data/catalog_builder.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/category.dart';
import '../widgets/channel_grid.dart';
import '../../../../core/routes/app_routes.dart';

class LiveTvScreen extends ConsumerWidget {
  const LiveTvScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogState = ref.watch(catalogProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: catalogState.when(
          loading: () => Builder(
            builder: (context) {
              final layout = AppLayout.of(context);
              return ChannelGridSkeleton(
                titleWidth: 150,
                crossAxisCount: layout.isWide ? 4 : 2,
                padding: EdgeInsets.all(layout.gutter),
              );
            },
          ),
          error: (error, _) => ErrorState(
            title: 'Live TV is unavailable',
            message: '$error',
            onRetry: () => ref.read(catalogProvider.notifier).refresh(),
          ),
          data: (catalog) => _LiveContent(catalog: catalog),
        ),
      ),
    );
  }
}

class _LiveContent extends ConsumerWidget {
  const _LiveContent({required this.catalog});

  final Catalog catalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = AppLayout.of(context);
    final selected = ref.watch(liveCategoryFilterProvider);
    final categories = categoriesFor(catalog);
    final channels = catalog.channelsIn(selected);
    final category = selected == null ? null : catalog.categoryById(selected);

    if (selected != null && !categories.any((c) => c.id == selected)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(liveCategoryFilterProvider.notifier).select(null);
      });
    }

    final grid = ChannelGrid(
      channels: channels,
      catalog: catalog,
      label: category?.name ?? 'Live TV',
      autofocusFirst: layout.isTelevisionFriendly,
      padding: EdgeInsets.only(
        left: layout.isWide ? 0 : layout.gutter,
        right: layout.gutter,
        top: Space.sm,
        bottom: Space.huge,
      ),
      emptyState: const EmptyState(
        icon: Icons.live_tv_rounded,
        title: 'Nothing here yet',
        message: 'This category has no live channels right now.',
      ),
    );

    // Phones and tablets pull down to refetch the playlist, matching Home.
    final scrollableGrid = layout.isTelevisionFriendly
        ? grid
        : RefreshIndicator(
            color: AppColors.primary,
            backgroundColor: AppColors.surfaceElevated,
            onRefresh: () => ref.read(catalogProvider.notifier).refresh(),
            child: grid,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeader(
          title: 'Live TV',
          subtitle:
              '${channels.length} channels'
              '${category != null ? ' in ${category.name}' : ' across ${categories.length} categories'}',
          actions: [
            FocusIconButton(
              icon: Icons.search_rounded,
              tooltip: 'Search channels',
              onPressed: () => context.goSearch(),
            ),
          ],
        ),
        Expanded(
          child: layout.isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(left: layout.gutter),
                      child: _CategoryRail(
                        catalog: catalog,
                        categories: categories,
                        selected: selected,
                        onSelect: (id) => ref
                            .read(liveCategoryFilterProvider.notifier)
                            .select(id),
                      ),
                    ),
                    const SizedBox(width: Space.xl),
                    Expanded(child: scrollableGrid),
                  ],
                )
              : Column(
                  children: [
                    CategoryStrip(
                      items: [
                        CategoryStripItem(
                          id: null,
                          label: 'All',
                          count: catalog.channels.length,
                        ),
                        for (final category in categories)
                          CategoryStripItem(
                            id: category.id,
                            label: category.name,
                            count: catalog.byCategory[category.id]?.length ?? 0,
                          ),
                      ],
                      selectedId: selected,
                      onSelect: (id) => ref
                          .read(liveCategoryFilterProvider.notifier)
                          .select(id),
                    ),
                    const SizedBox(height: Space.sm),
                    Expanded(child: scrollableGrid),
                  ],
                ),
        ),
        const AdBanner(placement: 'live'),
      ],
    );
  }
}

class _CategoryRail extends StatelessWidget {
  const _CategoryRail({
    required this.catalog,
    required this.categories,
    required this.selected,
    required this.onSelect,
  });

  final Catalog catalog;
  final List<Category> categories;
  final String? selected;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 196,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 10, bottom: Space.sm),
            child: Text(
              'Categories',
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: Space.huge, right: 4),
              children: [
                _CategoryRow(
                  label: 'All channels',
                  count: catalog.channels.length,
                  selected: selected == null,
                  onSelect: () => onSelect(null),
                ),
                for (final category in categories)
                  _CategoryRow(
                    label: category.name,
                    count: catalog.byCategory[category.id]?.length ?? 0,
                    selected: selected == category.id,
                    onSelect: () => onSelect(category.id),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.label,
    required this.count,
    required this.selected,
    required this.onSelect,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: FocusableCard(
        onSelect: onSelect,
        borderRadius: Radii.sm,
        scale: 1.01,
        semanticLabel: '$label, $count channels',
        showIdleBorder: false,
        child: AnimatedContainer(
          duration: Motion.base,
          curve: Motion.emphasized,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0x38F5B454), Color(0x0AF5B454)],
                  )
                : const LinearGradient(
                    colors: [Colors.transparent, Colors.transparent],
                  ),
            borderRadius: BorderRadius.circular(Radii.sm),
            border: Border.all(
              color: selected
                  ? AppColors.primary.withValues(alpha: 0.22)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: Motion.fast,
                width: 2,
                height: 16,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$count',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: selected
                      ? AppColors.primaryBright
                      : AppColors.textFaint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
