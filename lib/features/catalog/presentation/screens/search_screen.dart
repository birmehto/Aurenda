import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/theme/app_animator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_layout.dart';
import '../../../../core/utils/channel_identity.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/channel_logo.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../../../core/widgets/page_header.dart';
import '../../../ads/presentation/ad_banner.dart';
import '../../../history/history_controller.dart';
import '../../../search/application/search_history_controller.dart';
import '../../application/catalog_providers.dart';
import '../../application/search_field_controller.dart';
import '../../data/catalog_builder.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/channel.dart';
import '../widgets/channel_grid.dart';
import '../../../../core/routes/app_routes.dart';

class SearchScreen extends ConsumerWidget {
  const SearchScreen({super.key});

  static const _logger = AppLogger('search');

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

  String _mode(Catalog? catalog, String query, List<Channel> results) {
    if (catalog == null) return 'loading';
    if (query.trim().isEmpty) return 'landing';
    if (results.isEmpty) return 'empty';
    return 'results';
  }

  Widget _searchBody(
    BuildContext context,
    WidgetRef ref, {
    required AppLayout layout,
    required SearchField field,
    required Catalog? catalog,
    required String query,
    required List<Channel> results,
    required ThemeData theme,
  }) {
    final mode = _mode(catalog, query, results);
    return switch (mode) {
      'loading' => const EmptyState(
        icon: Icons.search_rounded,
        title: 'Search is warming up',
        message:
            'Your channel library is still loading. Try again in a moment.',
      ),
      'landing' => _SearchLanding(
        catalog: catalog!,
        onApplyQuery: (value) => _applyQuery(ref, field, value),
      ),
      'empty' => EmptyState(
        icon: Icons.search_off_rounded,
        title: 'No channels match “$query”',
        message: 'Try a shorter name, a channel number, or browse a category instead.',
        actionLabel: 'Clear search',
        onAction: () {
          field.controller.clear();
          _update(ref, '');
        },
      ),
      _ => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: layout.gutter),
            child: Text(
              '${results.length} ${results.length == 1 ? 'result' : 'results'} for “$query”',
              style: theme.textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: Space.sm),
          Expanded(
            child: ChannelGrid(
              channels: results,
              catalog: catalog!,
              label: 'Search',
              autofocusFirst: layout.isTelevisionFriendly,
            ),
          ),
        ],
      ),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = AppLayout.of(context);
    final field = ref.watch(searchFieldProvider);
    final catalog = ref.watch(catalogProvider).value;
    final query = ref.watch(searchQueryProvider);
    final results = ref.watch(searchResultsProvider);
    final isTelevision = ref.watch(
      deviceProfileProvider.select((profile) => profile.isTelevision),
    );
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PageHeader(
                  title: 'Search',
                  actions: [
                    FocusIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close search',
                      onPressed: () => context.goHome(),
                    ),
                  ],
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    layout.gutter,
                    Space.sm,
                    layout.gutter,
                    Space.md,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Focus(
                      canRequestFocus: false,
                      skipTraversal: true,
                      // Let D-pad and keyboard users leave the field for the
                      // results or header instead of trapping focus inside.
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
                        autofocus: !isTelevision,
                        onChanged: (value) => _update(ref, value),
                        onTapOutside: (_) => FocusScope.of(context).unfocus(),
                        textInputAction: TextInputAction.search,
                        onSubmitted: (value) {
                          ref
                              .read(searchHistoryProvider.notifier)
                              .remember(value);
                          _logger.info(
                            'Search submitted',
                            detail:
                                '${ref.read(searchResultsProvider).length} results',
                          );
                        },
                        style: const TextStyle(
                          fontSize: 15.5,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Channel name or number',
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: theme.colorScheme.primary,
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
                                    field.controller.clear();
                                    _update(ref, '');
                                  },
                                ),
                        ),
                      ).appFadeSlide(beginY: 0.04),
                    ),
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: AppAnimator.duration(context, AppAnimator.slow),
                    switchInCurve: AppAnimator.emphasized,
                    switchOutCurve: AppAnimator.exit,
                    transitionBuilder: (child, animation) =>
                        AppAnimator.fadeSlideTransition(
                          child,
                          animation,
                          offset: const Offset(0, 0.02),
                        ),
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      alignment: Alignment.topLeft,
                      children: [
                        // Outgoing mode content must not hold focus or taps
                        // while it fades away.
                        for (final child in previousChildren)
                          ExcludeFocus(child: IgnorePointer(child: child)),
                        ?currentChild,
                      ],
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(_mode(catalog, query, results)),
                      child: _searchBody(
                        context,
                        ref,
                        layout: layout,
                        field: field,
                        catalog: catalog,
                        query: query,
                        results: results,
                        theme: theme,
                      ),
                    ),
                  ),
                ),
                const AdBanner(placement: 'search'),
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

    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: ListView(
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
                      borderRadius: Radii.pill,
                      scale: 1.0,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 44),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          gradient: AppColors.chipIdle,
                          borderRadius: BorderRadius.circular(Radii.pill),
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
                      context.goLive();
                    },
                    borderRadius: Radii.sm,
                    scale: 1.03,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        gradient: AppColors.surfaceLift,
                        borderRadius: BorderRadius.circular(Radii.sm),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: ChannelIdentity.palette(category.name)[1],
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: ChannelIdentity.palette(
                                    category.name,
                                  )[1].withValues(alpha: 0.4),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            category.name,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(color: AppColors.textPrimary),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            '${catalog.byCategory[category.id]?.length ?? 0}',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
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
              'Quick picks',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: Space.md),
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.sm,
              children: [
                for (final channel in catalog.channels.take(
                  layout.isCompact ? 5 : 8,
                ))
                  FocusableCard(
                    onSelect: () => onApplyQuery(channel.name),
                    borderRadius: Radii.md,
                    scale: 1.02,
                    semanticLabel: 'Search ${channel.name}',
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 46),
                      padding: const EdgeInsets.fromLTRB(8, 7, 14, 7),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(Radii.md),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ChannelLogo(
                            name: channel.name,
                            logoUrl: channel.logoUrl,
                            size: 30,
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
                  ),
              ],
            ),
            const SizedBox(height: Space.xxl),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.keyboard_alt_outlined,
                    size: 15,
                    color: AppColors.textFaint,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Search by name or number — try 101.',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
