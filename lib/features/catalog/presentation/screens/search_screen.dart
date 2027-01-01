import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_layout.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/channel_logo.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../../../core/widgets/page_header.dart';
import '../../../ads/presentation/inline_native_ad.dart';
import '../../../history/history_controller.dart';
import '../../../search/application/search_history_controller.dart';
import '../../application/catalog_providers.dart';
import '../../application/search_field_controller.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/channel.dart';
import '../widgets/channel_list.dart';

class SearchScreen extends ConsumerWidget {
  const SearchScreen({super.key});

  void _update(WidgetRef ref, String value) {
    ref.read(searchQueryProvider.notifier).update(value);
  }

  void _applyQuery(WidgetRef ref, SearchField field, String value) {
    field.controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    _update(ref, value);
    field.focusNode.requestFocus();
  }

  Widget _searchBody(
    BuildContext context,
    WidgetRef ref, {
    required AppLayout layout,
    required SearchField field,
    required Catalog? catalog,
    required String query,
    required List<Channel> results,
  }) {
    if (catalog == null) {
      return const EmptyState(
        icon: Icons.search_rounded,
        title: 'Loading channels',
        message:
            'Search will be ready as soon as your library finishes loading.',
      );
    }
    if (query.trim().isEmpty) {
      return _SearchLanding(
        catalog: catalog,
        onApplyQuery: (value) => _applyQuery(ref, field, value),
      );
    }
    if (results.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: 'No channels match “$query”',
        message: 'Try a shorter name, a channel number, or browse a category.',
        actionLabel: 'Clear search',
        onAction: () {
          field.controller.clear();
          _update(ref, '');
        },
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            layout.gutter,
            0,
            layout.gutter,
            Space.xs,
          ),
          child: Text(
            '${results.length} ${results.length == 1 ? 'result' : 'results'}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.colors.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Expanded(
          child: ChannelList(
            channels: results,
            catalog: catalog,
            label: 'Search',
            autofocusFirst: layout.isTelevisionFriendly,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = AppLayout.of(context);
    final colors = context.colors;
    final field = ref.watch(searchFieldProvider);
    final catalog = ref.watch(catalogProvider).value;
    final query = ref.watch(searchQueryProvider);
    final results = ref.watch(searchResultsProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PageHeader(title: 'Search'),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    layout.gutter,
                    0,
                    layout.gutter,
                    Space.md,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Focus(
                      canRequestFocus: false,
                      skipTraversal: true,
                      onKeyEvent: (node, event) {
                        if (event is! KeyDownEvent) {
                          return KeyEventResult.ignored;
                        }
                        if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                          FocusManager.instance.primaryFocus?.focusInDirection(
                            TraversalDirection.down,
                          );
                          return KeyEventResult.handled;
                        }
                        if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                          FocusManager.instance.primaryFocus?.focusInDirection(
                            TraversalDirection.up,
                          );
                          return KeyEventResult.handled;
                        }
                        return KeyEventResult.ignored;
                      },
                      child: TextField(
                        controller: field.controller,
                        focusNode: field.focusNode,
                        autofocus: false,
                        onChanged: (value) => _update(ref, value),
                        onTapOutside: (_) => FocusScope.of(context).unfocus(),
                        textInputAction: TextInputAction.search,
                        onSubmitted: (value) {
                          ref
                              .read(searchHistoryProvider.notifier)
                              .remember(value);
                        },
                        style: TextStyle(
                          fontSize: 15,
                          color: colors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Channels, categories, or numbers',
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: colors.textMuted,
                          ),
                          suffixIcon: query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                  ),
                                  color: colors.textMuted,
                                  onPressed: () {
                                    field.controller.clear();
                                    _update(ref, '');
                                  },
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _searchBody(
                    context,
                    ref,
                    layout: layout,
                    field: field,
                    catalog: catalog,
                    query: query,
                    results: results,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchLanding extends ConsumerWidget {
  const _SearchLanding({required this.catalog, required this.onApplyQuery});

  final Catalog catalog;
  final ValueChanged<String> onApplyQuery;

  static const _tilePalette = [
    Color(0xFF8E2438),
    Color(0xFF1F4D8F),
    Color(0xFF156962),
    Color(0xFF6B3A7E),
    Color(0xFF9C4A1A),
    Color(0xFF216645),
    Color(0xFF39428A),
    Color(0xFF7D2E5E),
    Color(0xFF2B5B78),
    Color(0xFF6D5823),
  ];

  static IconData _iconFor(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('news')) return Icons.newspaper_rounded;
    if (lower.contains('sport')) return Icons.sports_soccer_rounded;
    if (lower.contains('music')) return Icons.music_note_rounded;
    if (lower.contains('movie') || lower.contains('film')) {
      return Icons.movie_outlined;
    }
    if (lower.contains('doc')) return Icons.public_rounded;
    if (lower.contains('kid') || lower.contains('anim')) {
      return Icons.animation_rounded;
    }
    if (lower.contains('relig')) return Icons.auto_awesome_outlined;
    if (lower.contains('cultur')) return Icons.theater_comedy_outlined;
    if (lower.contains('entertain')) return Icons.tv_rounded;
    if (lower.contains('cook') || lower.contains('food')) {
      return Icons.restaurant_rounded;
    }
    return Icons.live_tv_rounded;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = AppLayout.of(context);
    final colors = context.colors;
    final recentQueries = ref.watch(searchHistoryProvider);
    final historyIds = ref.watch(historyProvider);
    final recent = [for (final id in historyIds) catalog.channelById(id)]
        .whereType<Channel>()
        .take(6)
        .toList();
    final categories = ref.watch(catalogCategoriesProvider).take(12).toList();
    final crossAxisCount = layout.isWide ? 4 : 2;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        layout.gutter,
        Space.xs,
        layout.gutter,
        Space.xxxl,
      ),
      children: [
        if (recentQueries.isNotEmpty) ...[
          SectionHeader(
            title: 'Recent searches',
            actionLabel: 'Clear',
            onAction: () => ref.read(searchHistoryProvider.notifier).clear(),
          ),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final term in recentQueries)
                FocusableCard(
                  onSelect: () => onApplyQuery(term),
                  borderRadius: Radii.md,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 40),
                    padding: const EdgeInsets.symmetric(horizontal: Space.md),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(Radii.md),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 15,
                          color: colors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          term,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Space.xxl),
        ],
        if (recent.isNotEmpty) ...[
          const SectionHeader(title: 'Recently watched'),
          const SizedBox(height: Space.sm),
          SizedBox(
            height: 54,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recent.length,
              separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
              itemBuilder: (context, index) {
                final channel = recent[index];
                return FocusableCard(
                  onSelect: () => onApplyQuery(channel.name),
                  borderRadius: Radii.md,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.sm + 2,
                      vertical: Space.xs + 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(Radii.md),
                    ),
                    child: Row(
                      children: [
                        ChannelLogo(
                          name: channel.name,
                          logoUrl: channel.logoUrl,
                          width: 44,
                          height: 30,
                          borderRadius: Radii.xs,
                          showPlate: channel.hasLogo,
                          imagePaddingFactor: 0.14,
                        ),
                        const SizedBox(width: Space.sm + 2),
                        Text(
                          channel.name,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: Space.xxl),
        ],
        const SectionHeader(title: 'Browse categories'),
        const SizedBox(height: Space.md),
        GridView.builder(
          shrinkWrap: true,
          addAutomaticKeepAlives: false,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: categories.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: Space.md,
            crossAxisSpacing: Space.md,
            childAspectRatio: 1.75,
          ),
          itemBuilder: (context, index) {
            final category = categories[index];
            final count = catalog.byCategory[category.id]?.length ?? 0;
            final color = _tilePalette[index % _tilePalette.length];
            return _CategoryEditorialTile(
              category: category,
              count: count,
              color: color,
              icon: _iconFor(category.name),
              onSelect: () {
                ref
                    .read(liveCategoryFilterProvider.notifier)
                    .select(category.id);
                context.goLive();
              },
            );
          },
        ),
        const InlineNativeAd(
          placement: 'search_inline',
          padding: EdgeInsets.only(top: Space.xxl),
        ),
      ],
    );
  }
}

class _CategoryEditorialTile extends StatelessWidget {
  const _CategoryEditorialTile({
    required this.category,
    required this.count,
    required this.color,
    required this.icon,
    required this.onSelect,
  });

  final Category category;
  final int count;
  final Color color;
  final IconData icon;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return FocusableCard(
      onSelect: onSelect,
      borderRadius: Radii.md,
      semanticLabel: '${category.name}, $count channels',
      child: SizedBox.expand(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(Radii.md),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color, Color.lerp(color, Colors.black, 0.28)!],
            ),
          ),
          child: Stack(
            clipBehavior: Clip.antiAlias,
            children: [
              Positioned(
                right: -8,
                bottom: -8,
                child: Icon(
                  icon,
                  size: 62,
                  color: Colors.white.withValues(alpha: 0.16),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(Space.md + 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      category.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      '$count channels',
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: Colors.white.withValues(alpha: 0.80),
                      ),
                    ),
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
