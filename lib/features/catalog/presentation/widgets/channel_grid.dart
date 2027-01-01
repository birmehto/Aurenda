import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/navigation/playback_navigation.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_layout.dart';
import '../../../settings/application/settings_controller.dart';
import '../../../settings/domain/app_settings.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/channel.dart';
import 'channel_tile.dart';

/// Responsive channel grid shared by Live TV (Grid view), Search, and Saved.
class ChannelGrid extends ConsumerWidget {
  const ChannelGrid({
    super.key,
    required this.channels,
    required this.catalog,
    required this.label,
    this.autofocusFirst = false,
    this.padding,
    this.onLongPressChannel,
    this.onSelectChannel,
    this.emptyState,
    this.inlineAd,
    this.inlineAdAfterCount = 8,
  });

  final List<Channel> channels;
  final Catalog catalog;
  final String label;
  final bool autofocusFirst;
  final EdgeInsets? padding;
  final void Function(Channel channel)? onLongPressChannel;
  final void Function(Channel channel)? onSelectChannel;
  final Widget? emptyState;
  final Widget? inlineAd;
  final int inlineAdAfterCount;

  static double minTileFor(double available) {
    if (available < 520) return 148;
    if (available < 900) return 152;
    return 172;
  }

  Widget _tileFor(
    BuildContext context,
    WidgetRef ref,
    Channel channel,
    int index,
    bool showNumbers,
    double tileWidth,
  ) {
    return RepaintBoundary(
      child: ChannelTile(
        channel: channel,
        width: tileWidth,
        categoryName: catalog.categoryName(channel.categoryId),
        autofocus: autofocusFirst && index == 0,
        showNumber: showNumbers,
        onSelect: () => onSelectChannel != null
            ? onSelectChannel!(channel)
            : openChannel(context, ref, channel, channels, label: label),
        onLongPress: onLongPressChannel == null
            ? null
            : () => onLongPressChannel!(channel),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (channels.isEmpty && emptyState != null) return emptyState!;
    final layout = AppLayout.of(context);
    final gridDensity = ref.watch(
      settingsProvider.select((settings) => settings.gridDensity),
    );
    final showNumbers = ref.watch(
      settingsProvider.select((settings) => settings.showChannelNumbers),
    );
    final resolvedPadding =
        padding ??
        EdgeInsets.only(
          left: layout.gutter,
          right: layout.gutter,
          top: Space.md,
          bottom: Space.huge,
        );
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth - resolvedPadding.horizontal;
        final densityOffset = gridDensity == GridDensity.compact ? 14.0 : 0.0;
        final minTile = minTileFor(available) - densityOffset;
        final columns = layout.gridColumnsFor(available, minTile);
        const crossSpacing = Space.md;
        final tileWidth = (available - (columns - 1) * crossSpacing) / columns;
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final captionHeight = (44.0 * textScale).clamp(44.0, 64.0);
        final delegate = SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: Space.lg,
          crossAxisSpacing: crossSpacing,
          mainAxisExtent: tileWidth * 9 / 16 + captionHeight,
        );

        final ad = inlineAd;
        if (ad == null || channels.length < inlineAdAfterCount) {
          return GridView.builder(
            padding: resolvedPadding,
            addAutomaticKeepAlives: false,
            scrollCacheExtent: const ScrollCacheExtent.pixels(640),
            physics: const AlwaysScrollableScrollPhysics(),
            gridDelegate: delegate,
            itemCount: channels.length,
            itemBuilder: (context, index) => _tileFor(
              context,
              ref,
              channels[index],
              index,
              showNumbers,
              tileWidth,
            ),
          );
        }

        final roundedSplit =
            ((inlineAdAfterCount + columns - 1) ~/ columns) * columns;
        final firstCount = roundedSplit.clamp(0, channels.length);
        final remainingCount = channels.length - firstCount;
        final sidePadding = EdgeInsets.only(
          left: resolvedPadding.left,
          right: resolvedPadding.right,
        );

        return CustomScrollView(
          scrollCacheExtent: const ScrollCacheExtent.pixels(640),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                resolvedPadding.left,
                resolvedPadding.top,
                resolvedPadding.right,
                remainingCount > 0 ? Space.sm : 0,
              ),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _tileFor(
                    context,
                    ref,
                    channels[index],
                    index,
                    showNumbers,
                    tileWidth,
                  ),
                  childCount: firstCount,
                  addAutomaticKeepAlives: false,
                ),
                gridDelegate: delegate,
              ),
            ),
            SliverPadding(
              padding: sidePadding,
              sliver: SliverToBoxAdapter(child: ad),
            ),
            if (remainingCount > 0)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  resolvedPadding.left,
                  0,
                  resolvedPadding.right,
                  resolvedPadding.bottom,
                ),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final channelIndex = firstCount + index;
                      return _tileFor(
                        context,
                        ref,
                        channels[channelIndex],
                        channelIndex,
                        showNumbers,
                        tileWidth,
                      );
                    },
                    childCount: remainingCount,
                    addAutomaticKeepAlives: false,
                  ),
                  gridDelegate: delegate,
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.only(bottom: resolvedPadding.bottom),
              ),
          ],
        );
      },
    );
  }
}
