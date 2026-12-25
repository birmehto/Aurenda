import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/channel.dart';
import 'channel_tile.dart';

/// A horizontally scrolling shelf of channels with a section header.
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
    this.tileWidth = 224,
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
  final EdgeInsets headerPadding;
  final bool showNumbers;

  @override
  Widget build(BuildContext context) {
    if (channels.isEmpty) return const SizedBox.shrink();
    final palette = AppPaletteTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: headerPadding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 14,
                          height: 3,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            gradient: palette.signalGradient,
                            borderRadius: BorderRadius.circular(Radii.pill),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                      ],
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Padding(
                        padding: const EdgeInsets.only(left: 22),
                        child: Text(
                          subtitle!,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textMuted),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onSeeAll != null)
                TextButton(
                  onPressed: onSeeAll,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('See all'),
                      SizedBox(width: 2),
                      Icon(Icons.chevron_right_rounded, size: 17),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: tileWidth * 3 / 4 + 12,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Colors.white, Colors.white, Colors.transparent],
              stops: [0, 0.96, 1],
            ).createShader(bounds),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              scrollCacheExtent: const ScrollCacheExtent.pixels(480),
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: channels.length,
              separatorBuilder: (_, _) => const SizedBox(width: Space.md),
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
        ),
      ],
    );
  }
}
