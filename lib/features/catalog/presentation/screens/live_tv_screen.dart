import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_layout.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/category_strip.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../../../core/widgets/page_header.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../ads/presentation/inline_native_ad.dart';
import '../../../settings/application/settings_controller.dart';
import '../../../settings/domain/app_settings.dart';
import '../../application/catalog_providers.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/category.dart';
import '../widgets/channel_grid.dart';
import '../widgets/channel_list.dart';

class LiveTvScreen extends ConsumerWidget {
  const LiveTvScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogState = ref.watch(catalogProvider);
    final layout = AppLayout.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: catalogState.when(
          loading: () => layout.isWide
              ? ChannelGridSkeleton(
                  titleWidth: 140,
                  crossAxisCount: 4,
                  padding: EdgeInsets.all(layout.gutter),
                )
              : const ChannelListSkeleton(),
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
    final colors = context.colors;
    final layout = AppLayout.of(context);
    final selected = ref.watch(liveCategoryFilterProvider);
    final viewMode = ref.watch(
      settingsProvider.select((settings) => settings.liveViewMode),
    );
    final useGrid = switch (viewMode) {
      LiveViewMode.grid => true,
      LiveViewMode.list => false,
      LiveViewMode.auto => true,
    };

    final categories = ref.watch(catalogCategoriesProvider);
    final validSelected =
        selected != null && categories.any((c) => c.id == selected)
        ? selected
        : null;
    final channels = catalog.channelsIn(validSelected);
    final category = validSelected == null
        ? null
        : catalog.categoryById(validSelected);
    final label = category?.name ?? 'Live TV';
    const emptyState = EmptyState(
      icon: Icons.live_tv_rounded,
      title: 'No channels here',
      message: 'This category has no live channels right now.',
    );

    final inlineAd = InlineNativeAd(
      placement: 'live_inline',
      padding: EdgeInsets.symmetric(
        horizontal: useGrid ? 0 : layout.gutter,
        vertical: Space.md,
      ),
    );

    final directory = useGrid
        ? ChannelGrid(
            channels: channels,
            catalog: catalog,
            label: label,
            autofocusFirst: layout.isTelevisionFriendly,
            inlineAd: inlineAd,
            inlineAdAfterCount: 12,
            padding: EdgeInsets.only(
              left: layout.isWide ? 0 : layout.gutter,
              right: layout.gutter,
              top: Space.md,
              bottom: Space.huge,
            ),
            emptyState: emptyState,
          )
        : ChannelList(
            channels: channels,
            catalog: catalog,
            label: label,
            autofocusFirst: layout.isTelevisionFriendly,
            inlineAd: inlineAd,
            inlineAdAfterCount: 12,
            emptyState: emptyState,
          );

    final scrollableDirectory = layout.isTelevisionFriendly
        ? directory
        : RefreshIndicator(
            color: context.accentColor,
            backgroundColor: colors.surface,
            onRefresh: () => ref.read(catalogProvider.notifier).refresh(),
            child: directory,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeader(
          title: 'Live TV',
          subtitle:
              '${channels.length} channels'
              '${category != null ? ' in ${category.name}' : ' · ${categories.length} categories'}',
          actions: [
            FocusIconButton(
              icon: useGrid ? Icons.view_list_rounded : Icons.grid_view_rounded,
              tooltip: useGrid ? 'Switch to list view' : 'Switch to grid view',
              onPressed: () => ref
                  .read(settingsProvider.notifier)
                  .setLiveViewMode(
                    useGrid ? LiveViewMode.list : LiveViewMode.grid,
                  ),
            ),
          ],
        ),
        Expanded(
          child: layout.isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CategoryRail(
                      catalog: catalog,
                      categories: categories,
                      selected: validSelected,
                      autofocusSelected: channels.isEmpty,
                      onSelect: (id) => ref
                          .read(liveCategoryFilterProvider.notifier)
                          .select(id),
                    ),
                    const SizedBox(width: Space.lg),
                    Expanded(child: scrollableDirectory),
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
                        for (final cat in categories)
                          CategoryStripItem(
                            id: cat.id,
                            label: cat.name,
                            count: catalog.byCategory[cat.id]?.length ?? 0,
                          ),
                      ],
                      selectedId: validSelected,
                      onSelect: (id) => ref
                          .read(liveCategoryFilterProvider.notifier)
                          .select(id),
                    ),
                    Expanded(child: scrollableDirectory),
                  ],
                ),
        ),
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
    this.autofocusSelected = false,
  });

  final Catalog catalog;
  final List<Category> categories;
  final String? selected;
  final ValueChanged<String?> onSelect;
  final bool autofocusSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: 204,
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: colors.border)),
      ),
      child: ListView(
        addAutomaticKeepAlives: false,
        padding: const EdgeInsets.fromLTRB(
          Space.md,
          Space.sm,
          Space.md,
          Space.lg,
        ),
        children: [
          _CategoryRow(
            label: 'All channels',
            count: catalog.channels.length,
            selected: selected == null,
            autofocus: autofocusSelected && selected == null,
            onSelect: () => onSelect(null),
          ),
          for (final category in categories)
            _CategoryRow(
              label: category.name,
              count: catalog.byCategory[category.id]?.length ?? 0,
              selected: selected == category.id,
              autofocus: autofocusSelected && selected == category.id,
              onSelect: () => onSelect(category.id),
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
    this.autofocus = false,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onSelect;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = context.accentColor;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: FocusableCard(
        onSelect: onSelect,
        autofocus: autofocus,
        borderRadius: Radii.sm,
        semanticLabel: '$label, $count channels',
        semanticToggled: selected,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(
            horizontal: Space.md,
            vertical: Space.sm,
          ),
          decoration: BoxDecoration(
            color: selected ? context.accentContainerColor : null,
            borderRadius: BorderRadius.circular(Radii.sm),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? colors.textPrimary : colors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: Space.sm),
              Text(
                '$count',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: selected ? accent : colors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
