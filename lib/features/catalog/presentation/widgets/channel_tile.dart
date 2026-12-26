import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/channel_identity.dart';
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
    final identity = ChannelIdentity.palette(channel.name);
    final scaler = MediaQuery.textScalerOf(context);

    final tile = LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = constraints.maxWidth;
        final logoRatio = tileWidth >= 240
            ? 0.44
            : (tileWidth >= 190 ? 0.42 : 0.40);
        final logoSize = (tileWidth * logoRatio).clamp(36.0, 108.0);
        // At very large text scales the caption keeps every spare pixel for
        // the channel title and drops the secondary category line.
        final showMeta = tileWidth >= 132 && scaler.scale(10.5) <= 16;
        final showLongNumber = tileWidth >= 150;
        final number = channel.number;

        return AspectRatio(
          aspectRatio: 4 / 3,
          child: AnimatedContainer(
            duration: Motion.fast,
            curve: Motion.emphasized,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(
                    AppColors.surfaceElevated,
                    identity[0],
                    _focused ? 0.58 : 0.40,
                  )!,
                  Color.lerp(
                    AppColors.surface,
                    identity[0],
                    _focused ? 0.30 : 0.18,
                  )!,
                  AppColors.surfaceElevated,
                ],
                stops: const [0, 0.58, 1],
              ),
              borderRadius: BorderRadius.circular(Radii.lg),
            ),
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.hardEdge,
              children: [
                // Broadcast glow behind the identity tile.
                Positioned(
                  top: -tileWidth * 0.28,
                  right: -tileWidth * 0.18,
                  width: tileWidth * 0.86,
                  height: tileWidth * 0.86,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            identity[1].withValues(
                              alpha: _focused ? 0.26 : 0.17,
                            ),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Channel identity artwork, lifted clear of the caption.
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: showMeta ? 30 : 18),
                    child: Align(
                      alignment: const Alignment(0, -0.12),
                      child: AnimatedScale(
                        scale: _focused ? 1.06 : 1,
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
                ),
                // Top-left: channel number anchor.
                if (widget.showNumber && number != null)
                  Positioned(
                    top: 8,
                    left: 9,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.40),
                        borderRadius: BorderRadius.circular(Radii.pill),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.10),
                        ),
                      ),
                      child: Text(
                        showLongNumber ? 'CH $number' : '$number',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.25,
                          height: 1.1,
                          fontFeatures: [FontFeature.tabularFigures()],
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                // Top-right: play badge on keyboard/D-pad focus.
                if (_focused)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        gradient: palette.buttonGradient,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: palette.primary.withValues(alpha: 0.45),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.play_arrow_rounded,
                        size: 16,
                        color: palette.onButton,
                      ),
                    ),
                  ),
                // Bottom scrim for legible overlaid captions.
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: FractionallySizedBox(
                      heightFactor: 0.64,
                      widthFactor: 1,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                AppColors.ink.withValues(alpha: 0.72),
                                AppColors.ink.withValues(alpha: 0.94),
                              ],
                              stops: const [0, 0.56, 1],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 10,
                  bottom: 9,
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
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                          color: AppColors.textPrimary,
                          height: 1.22,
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
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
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
        borderRadius: Radii.lg,
        scale: 1.0,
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
