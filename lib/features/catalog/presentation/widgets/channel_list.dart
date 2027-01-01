import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/navigation/playback_navigation.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../favorites/favorites_controller.dart';
import '../../../settings/application/settings_controller.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/channel.dart';
import 'channel_row.dart';

/// Vertical broadcast directory shared by Live TV, Search results, and Saved.
///
/// Favourite toggles are scoped per row via Riverpod `select`, so saving one
/// channel rebuilds only that single icon instead of the entire list.
class ChannelList extends ConsumerWidget {
  const ChannelList({
    super.key,
    required this.channels,
    required this.catalog,
    required this.label,
    this.autofocusFirst = false,
    this.padding,
    this.onSelectChannel,
    this.onLongPressChannel,
    this.onToggleFavorite,
    this.emptyState,
    this.inlineAd,
    this.inlineAdAfterCount = 8,
    this.trailingBuilder,
  });

  final List<Channel> channels;
  final Catalog catalog;
  final String label;
  final bool autofocusFirst;
  final EdgeInsets? padding;
  final void Function(Channel channel)? onSelectChannel;
  final void Function(Channel channel)? onLongPressChannel;
  final void Function(Channel channel)? onToggleFavorite;
  final Widget? emptyState;
  final Widget? inlineAd;
  final int inlineAdAfterCount;
  final Widget? Function(Channel channel)? trailingBuilder;

  Widget _buildRow(
    BuildContext context,
    WidgetRef ref,
    Channel channel,
    int index, {
    required bool showNumbers,
  }) {
    return RepaintBoundary(
      child: _ChannelListItem(
        channel: channel,
        categoryName: catalog.categoryName(channel.categoryId),
        showNumber: showNumbers,
        autofocus: autofocusFirst && index == 0,
        trailing: trailingBuilder?.call(channel),
        onToggleFavorite: trailingBuilder != null
            ? null
            : () {
                if (onToggleFavorite != null) {
                  onToggleFavorite!(channel);
                } else {
                  ref.read(favoritesProvider.notifier).toggle(channel.id);
                }
              },
        onLongPress: onLongPressChannel == null
            ? null
            : () => onLongPressChannel!(channel),
        onSelect: () => onSelectChannel != null
            ? onSelectChannel!(channel)
            : openChannel(context, ref, channel, channels, label: label),
      ),
    );
  }

  Widget _divider(AirlitColors colors) => Divider(
    height: 1,
    color: colors.border.withValues(alpha: 0.5),
    indent: Space.lg + 60 + Space.md + 2,
    endIndent: Space.lg,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (channels.isEmpty && emptyState != null) return emptyState!;
    final colors = context.colors;
    final showNumbers = ref.watch(
      settingsProvider.select((settings) => settings.showChannelNumbers),
    );
    final resolvedPadding =
        padding ?? const EdgeInsets.only(bottom: Space.huge);

    final ad = inlineAd;
    final hasAd = ad != null && channels.length >= inlineAdAfterCount;

    if (!hasAd) {
      return ListView.separated(
        padding: resolvedPadding,
        addAutomaticKeepAlives: false,
        scrollCacheExtent: const ScrollCacheExtent.pixels(640),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: channels.length,
        separatorBuilder: (_, _) => _divider(colors),
        itemBuilder: (context, index) => _buildRow(
          context,
          ref,
          channels[index],
          index,
          showNumbers: showNumbers,
        ),
      );
    }

    final firstCount = inlineAdAfterCount.clamp(0, channels.length);
    final remainingCount = channels.length - firstCount;
    final total = firstCount + 1 + remainingCount;

    return ListView.builder(
      padding: resolvedPadding,
      addAutomaticKeepAlives: false,
      scrollCacheExtent: const ScrollCacheExtent.pixels(640),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: total,
      itemBuilder: (context, slot) {
        if (slot < firstCount) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildRow(
                context,
                ref,
                channels[slot],
                slot,
                showNumbers: showNumbers,
              ),
              if (slot < firstCount - 1) _divider(colors),
            ],
          );
        }
        if (slot == firstCount) {
          return ad;
        }
        final channelIndex = slot - 1;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildRow(
              context,
              ref,
              channels[channelIndex],
              channelIndex,
              showNumbers: showNumbers,
            ),
            if (channelIndex < channels.length - 1) _divider(colors),
          ],
        );
      },
    );
  }
}

class _ChannelListItem extends ConsumerWidget {
  const _ChannelListItem({
    required this.channel,
    required this.categoryName,
    required this.showNumber,
    required this.autofocus,
    required this.onSelect,
    this.onLongPress,
    this.onToggleFavorite,
    this.trailing,
  });

  final Channel channel;
  final String categoryName;
  final bool showNumber;
  final bool autofocus;
  final VoidCallback onSelect;
  final VoidCallback? onLongPress;
  final VoidCallback? onToggleFavorite;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      favoritesProvider.select((favorites) => favorites.contains(channel.id)),
    );
    return ChannelRow(
      channel: channel,
      categoryName: categoryName,
      showNumber: showNumber,
      isFavorite: isFavorite,
      autofocus: autofocus,
      trailing: trailing,
      onToggleFavorite: onToggleFavorite,
      onLongPress: onLongPress,
      onSelect: onSelect,
    );
  }
}
