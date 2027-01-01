import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_states.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/channel.dart';
import 'channel_tile.dart';

/// Horizontal shelf of channels using the shared [SectionHeader].
class ChannelRail extends StatelessWidget {
  const ChannelRail({
    super.key,
    required this.title,
    required this.channels,
    required this.catalog,
    required this.onSelect,
    this.subtitle,
    this.onSeeAll,
    this.autofocusFirst = false,
    this.tileWidth = 176,
    this.headerPadding = EdgeInsets.zero,
    this.showNumbers = true,
  });

  final String title;
  final String? subtitle;
  final List<Channel> channels;
  final Catalog catalog;
  final ValueChanged<Channel> onSelect;
  final VoidCallback? onSeeAll;
  final bool autofocusFirst;
  final double tileWidth;
  final EdgeInsetsGeometry headerPadding;
  final bool showNumbers;

  @override
  Widget build(BuildContext context) {
    if (channels.isEmpty) return const SizedBox.shrink();
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final captionHeight = (42.0 * textScale).clamp(42.0, 62.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: title,
          subtitle: subtitle,
          actionLabel: onSeeAll == null ? null : 'See all',
          onAction: onSeeAll,
          padding: headerPadding,
        ),
        const SizedBox(height: Space.md),
        SizedBox(
          height: tileWidth * 9 / 16 + captionHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            addAutomaticKeepAlives: false,
            scrollCacheExtent: const ScrollCacheExtent.pixels(480),
            padding: EdgeInsets.symmetric(
              horizontal: headerPadding.horizontal / 2,
            ),
            itemCount: channels.length,
            separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
            itemBuilder: (context, index) {
              final channel = channels[index];
              return RepaintBoundary(
                child: ChannelTile(
                  channel: channel,
                  categoryName: catalog.categoryName(channel.categoryId),
                  onSelect: () => onSelect(channel),
                  autofocus: autofocusFirst && index == 0,
                  width: tileWidth,
                  showNumber: showNumbers,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
