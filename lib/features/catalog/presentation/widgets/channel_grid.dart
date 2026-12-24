import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../settings/application/settings_controller.dart';
import '../../../../core/navigation/playback_navigation.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_layout.dart';
import '../../domain/entities/catalog.dart';
import '../../../settings/domain/app_settings.dart';
import '../../domain/entities/channel.dart';
import 'channel_tile.dart';

/// Responsive channel grid shared by Live TV, Search and Favourites.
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
  });

  final List<Channel> channels;
  final Catalog catalog;
  final String label;
  final bool autofocusFirst;
  final EdgeInsets? padding;
  final void Function(Channel channel)? onLongPressChannel;
  final void Function(Channel channel)? onSelectChannel;
  final Widget? emptyState;

  /// Phones get a two-up grid: three columns made the 4:3 monitor cards too
  /// small to read channel names and numbers.
  static double minTileFor(double available) {
    if (available < 520) return 148;
    if (available < 900) return 138;
    return 166;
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
          top: Space.sm,
          bottom: Space.huge,
        );
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth - resolvedPadding.horizontal;
        final densityOffset = gridDensity == GridDensity.compact ? 14.0 : 0.0;
        final minTile = minTileFor(available) - densityOffset;
        final columns = layout.gridColumnsFor(available, minTile);
        return GridView.builder(
          padding: resolvedPadding,
          clipBehavior: Clip.none,
          scrollCacheExtent: const ScrollCacheExtent.pixels(640),
          physics: const AlwaysScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: Space.sm,
            crossAxisSpacing: Space.sm,
            childAspectRatio: 4 / 3,
          ),
          itemCount: channels.length,
          itemBuilder: (context, index) {
            final channel = channels[index];
            return RepaintBoundary(
              child: ChannelTile(
                channel: channel,
                categoryName: catalog.categoryName(channel.categoryId),
                autofocus: autofocusFirst && index == 0,
                showNumber: showNumbers,
                onSelect: () => onSelectChannel != null
                    ? onSelectChannel!(channel)
                    : openChannel(
                        context,
                        ref,
                        channel,
                        channels,
                        label: label,
                      ),
                onLongPress: onLongPressChannel == null
                    ? null
                    : () => onLongPressChannel!(channel),
              ),
            );
          },
        );
      },
    );
  }
}
