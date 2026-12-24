import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/channel_logo.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../domain/entities/channel.dart';

/// Clean broadcast monitor card used across home rails, grids, and search.
///
/// The channel logo stays centered on a neutral studio plate, live status and
/// channel number sit quietly in the top corners, and the title remains legible
/// in every state (never hidden on focus).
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
    final palette = AppPaletteTheme.of(context);

    final tile = LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = constraints.maxWidth;
        final logoRatio = tileWidth >= 240
            ? 0.42
            : (tileWidth >= 190 ? 0.40 : 0.38);
        final logoSize = (tileWidth * logoRatio).clamp(32.0, 96.0);
        final showMeta = tileWidth >= 132;

        return AspectRatio(
          aspectRatio: 4 / 3,
          child: AnimatedContainer(
            duration: Motion.fast,
            curve: Motion.emphasized,
            decoration: BoxDecoration(
              color: _focused
                  ? AppColors.surfaceHigh
                  : AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(Radii.lg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top artwork stage with quiet corner metadata.
                Expanded(
                  child: Stack(
                    children: [
                      // Subtle centered logo on neutral plate.
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: AnimatedScale(
                            scale: _focused ? 1.05 : 1,
                            duration: Motion.fast,
                            curve: Motion.emphasized,
                            child: ChannelLogo(
                              name: channel.name,
                              logoUrl: channel.logoUrl,
                              size: logoSize,
                              showPlate: channel.hasLogo,
                              lightPlate: true,
                            ),
                          ),
                        ),
                      ),
                      const Positioned(
                        top: 10,
                        left: 11,
                        child: LiveDot(size: 6),
                      ),
                      if (widget.showNumber && channel.number != null)
                        Positioned(
                          top: 8,
                          right: 11,
                          child: Text(
                            tileWidth >= 150
                                ? 'CH ${channel.number}'
                                : '${channel.number}',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                              fontFeatures: [FontFeature.tabularFigures()],
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                // Always-visible caption footer.
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 2, 10, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              channel.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                                height: 1.25,
                              ),
                            ),
                            if (showMeta &&
                                widget.categoryName != null &&
                                widget.categoryName!.isNotEmpty) ...[
                              const SizedBox(height: 1),
                              Text(
                                widget.categoryName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w400,
                                  color: AppColors.textMuted,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (_focused)
                        Container(
                          width: 26,
                          height: 26,
                          margin: const EdgeInsets.only(left: 6),
                          decoration: BoxDecoration(
                            gradient: palette.buttonGradient,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            size: 16,
                            color: palette.onButton,
                          ),
                        ),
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
        borderRadius: Radii.lg,
        scale: 1.02,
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
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(Radii.lg),
          border: Border.all(color: AppColors.border),
        ),
      ),
    );
    if (width != null) return SizedBox(width: width, child: tile);
    return tile;
  }
}
