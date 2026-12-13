import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_layout.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/channel_logo.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../data/catalog_builder.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/channel.dart';
import '../widgets/channel_grid.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _controller = TextEditingController(
    text: ref.read(searchQueryProvider),
  );
  final FocusNode _fieldNode = FocusNode(debugLabel: 'search-field');

  @override
  void dispose() {
    _controller.dispose();
    _fieldNode.dispose();
    super.dispose();
  }

  void _update(String value) {
    ref.read(searchQueryProvider.notifier).update(value);
  }

  void _applyQuery(String value) {
    _controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    _update(value);
    _fieldNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    final catalog = ref.watch(catalogProvider).value;
    final query = ref.watch(searchQueryProvider);
    final results = ref.watch(searchResultsProvider);
    final theme = Theme.of(context);

    // Keep the text field in sync when a recent search or channel chip sets
    // the query from outside the field.
    ref.listen<String>(searchQueryProvider, (previous, next) {
      if (_controller.text == next) return;
      _controller.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
    });

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    layout.gutter,
                    Space.md,
                    layout.gutter,
                    0,
                  ),
                  child: Row(
                    children: [
                      Text('Search', style: theme.textTheme.displaySmall),
                      const Spacer(),
                      FocusIconButton(
                        icon: Icons.close_rounded,
                        tooltip: 'Close search',
                        onPressed: () => context.go('/home'),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    layout.gutter,
                    Space.lg,
                    layout.gutter,
                    Space.md,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: TextField(
                        controller: _controller,
                        focusNode: _fieldNode,
                        autofocus: !layout.isTelevisionFriendly,
                        onChanged: _update,
                        onTapOutside: (_) => FocusScope.of(context).unfocus(),
                        textInputAction: TextInputAction.search,
                        onSubmitted: (value) {
                          ref
                              .read(searchHistoryProvider.notifier)
                              .remember(value);
                        },
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Channel name or number',
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 20,
                          ),
                          suffixIcon: query.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                  ),
                                  color: AppColors.textMuted,
                                  onPressed: () {
                                    _controller.clear();
                                    _update('');
                                  },
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: catalog == null
                      ? const EmptyState(
                          icon: Icons.search_rounded,
                          title: 'Search is warming up',
                          message: 'Your channel library is still loading. Try again in a moment.',
                        )
                      : query.trim().isEmpty
                      ? _SearchLanding(
                          catalog: catalog,
                          onApplyQuery: _applyQuery,
                        )
                      : results.isEmpty
                      ? EmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'No channels match “$query”',
                          message: 'Try a shorter name, a channel number, or browse a category instead.',
                          actionLabel: 'Clear search',
                          onAction: () {
                            _controller.clear();
                            _update('');
                          },
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: layout.gutter,
                              ),
                              child: Text(
                                '${results.length} ${results.length == 1 ? 'result' : 'results'} for “$query”',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            const SizedBox(height: Space.sm),
                            Expanded(
                              child: ChannelGrid(
                                channels: results,
                                catalog: catalog,
                                label: 'Search',
                                autofocusFirst: layout.isTelevisionFriendly,
                              ),
                            ),
                          ],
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = AppLayout.of(context);
    final recentQueries = ref.watch(searchHistoryProvider);
    final historyIds = ref.watch(historyProvider);
    final recent = [for (final id in historyIds) catalog.channelById(id)]
        .whereType<Channel>()
        .take(8)
        .toList();
    final categories = categoriesFor(catalog).take(10).toList();

    return ListView(
      padding: EdgeInsets.fromLTRB(
        layout.gutter,
        Space.sm,
        layout.gutter,
        Space.huge,
      ),
      children: [
        if (recentQueries.isNotEmpty) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recent searches',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              TextButton(
                onPressed: () =>
                    ref.read(searchHistoryProvider.notifier).clear(),
                child: const Text('Clear'),
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final term in recentQueries)
                FocusableCard(
                  onSelect: () => onApplyQuery(term),
                  borderRadius: Radii.sm,
                  scale: 1.03,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(Radii.sm),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.history_rounded,
                          size: 14,
                          color: AppColors.textMuted,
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
          Text(
            'Jump back in',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: Space.md),
          SizedBox(
            height: 58,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recent.length,
              separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
              itemBuilder: (context, index) {
                final channel = recent[index];
                return FocusableCard(
                  onSelect: () => onApplyQuery(channel.name),
                  borderRadius: Radii.sm,
                  scale: 1.03,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(Radii.sm),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        ChannelLogo(
                          name: channel.name,
                          logoUrl: channel.logoUrl,
                          size: 32,
                          showPlate: channel.hasLogo,
                          lightPlate: true,
                        ),
                        const SizedBox(width: 9),
                        Text(
                          channel.name,
                          style: Theme.of(context).textTheme.titleSmall,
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
        Text(
          'Browse categories',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: Space.md),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            for (final category in categories)
              FocusableCard(
                onSelect: () {
                  ref
                      .read(liveCategoryFilterProvider.notifier)
                      .select(category.id);
                  context.go('/live');
                },
                borderRadius: Radii.sm,
                scale: 1.03,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(Radii.sm),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        category.name,
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(color: AppColors.textPrimary),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '${catalog.byCategory[category.id]?.length ?? 0}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: AppColors.textFaint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.xxl),
        Text(
          'Search by channel name or number, for example 101.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textFaint),
        ),
      ],
    );
  }
}
