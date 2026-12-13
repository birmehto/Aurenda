import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/channel_logo.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../domain/entities/channel.dart';

/// The channel card used across home rails, grids and search results.
///
/// It reads as a small broadcast monitor: dark screen, quiet on-air dot, and
/// a caption strip carrying the channel name and category.
class ChannelTile extends StatefulWidget {
  const ChannelTile({
    super.key,
    required this.channel,
    required this.onSelect,
    this.categoryName,
    this.autofocus = false,
    this.showNumber = true,
    this.width,
    this.focusNode,
    this.onLongPress,
  });

  final Channel channel;
  final VoidCallback onSelect;
  final String? categoryName;
  final bool autofocus;
  final bool showNumber;
  final double? width;
  final FocusNode? focusNode;
  final VoidCallback? onLongPress;

  @override
  State<ChannelTile> createState() => _ChannelTileState();
}

class _ChannelTileState extends State<ChannelTile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final channel = widget.channel;
    final tile = LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = constraints.maxWidth;
        final logoSize = (tileWidth * 0.3).clamp(28.0, 56.0);
        final playSize = (tileWidth * 0.24).clamp(28.0, 40.0);
        return AspectRatio(
          aspectRatio: 4 / 3,
          child: ColoredBox(
            color: AppColors.surfaceElevated,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const ColoredBox(color: AppColors.ink),
                      Center(
                        child: AnimatedOpacity(
                          duration: Motion.fast,
                          opacity: _focused ? 0.32 : 1,
                          child: ChannelLogo(
                            name: channel.name,
                            logoUrl: channel.logoUrl,
                            size: logoSize,
                            showPlate: channel.hasLogo,
                            lightPlate: true,
                          ),
                        ),
                      ),
                      Center(
                        child: AnimatedScale(
                          duration: Motion.fast,
                          curve: Motion.emphasized,
                          scale: _focused ? 1 : 0.8,
                          child: AnimatedOpacity(
                            duration: Motion.fast,
                            opacity: _focused ? 1 : 0,
                            child: Container(
                              width: playSize,
                              height: playSize,
                              decoration: const BoxDecoration(
                                color: AppColors.paper,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.play_arrow_rounded,
                                size: playSize * 0.62,
                                color: AppColors.onPaper,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const Positioned(top: 9, left: 10, child: LiveDot()),
                      if (widget.showNumber && channel.number != null)
                        Positioned(
                          top: 7,
                          right: 10,
                          child: Text(
                            tileWidth >= 150
                                ? 'CH ${channel.number}'
                                : '${channel.number}',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 9.5,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.2,
                              fontFeatures: [FontFeature.tabularFigures()],
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 5, 10, 6),
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceElevated,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        channel.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0,
                          color: AppColors.textPrimary,
                          height: 1.2,
                        ),
                      ),
                      if (widget.categoryName != null &&
                          widget.categoryName!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          widget.categoryName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 0,
                            color: AppColors.textMuted,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    final content = GestureDetector(
      onLongPress: widget.onLongPress,
      child: FocusableCard(
        onSelect: widget.onSelect,
        autofocus: widget.autofocus,
        focusNode: widget.focusNode,
        borderRadius: Radii.md,
        semanticLabel:
            '${widget.channel.name}${widget.categoryName == null ? '' : ', ${widget.categoryName}'}',
        onFocusChange: (focused) {
          if (_focused != focused) setState(() => _focused = focused);
        },
        child: tile,
      ),
    );

    if (widget.width != null) {
      return SizedBox(width: widget.width, child: content);
    }
    return content;
  }
}

/// A placeholder tile that mirrors [ChannelTile]'s proportions.
class ChannelTileSkeleton extends StatelessWidget {
  const ChannelTileSkeleton({super.key, this.width});

  final double? width;

  @override
  Widget build(BuildContext context) {
    final tile = AspectRatio(
      aspectRatio: 4 / 3,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: AppColors.border),
        ),
      ),
    );
    if (width != null) return SizedBox(width: width, child: tile);
    return tile;
  }
}
