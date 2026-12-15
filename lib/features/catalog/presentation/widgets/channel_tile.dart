import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/channel_logo.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../domain/entities/channel.dart';

/// The channel card used across home rails, grids and search results.
///
/// Neutral monitor card: a calm surface, the logo large on its plate, and the
/// caption printed over a scrim at the bottom. Colour comes from the channel
/// artwork itself, never from a per-card tint, so a grid of these reads as one
/// system rather than a patchwork.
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
        final logoRatio = tileWidth >= 240
            ? 0.46
            : (tileWidth >= 190 ? 0.43 : 0.40);
        final logoSize = (tileWidth * logoRatio).clamp(30.0, 116.0);
        final playSize = (tileWidth * 0.26).clamp(30.0, 44.0);
        final showMeta = tileWidth >= 132;

        return AspectRatio(
          aspectRatio: 4 / 3,
          child: AnimatedContainer(
            duration: Motion.base,
            curve: Motion.emphasized,
            decoration: BoxDecoration(
              gradient: AppColors.surfaceLift,
              border: Border.all(
                color: _focused ? AppColors.borderStrong : AppColors.border,
              ),
              borderRadius: BorderRadius.circular(Radii.lg),
              boxShadow: _focused ? Elevation.card : null,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Glass edge: a single line of light along the top.
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: SizedBox(
                      height: 46,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: AppColors.surfaceGloss,
                        ),
                      ),
                    ),
                  ),
                ),
                // Artwork zone: logo large and centred, dimmed by the scrim so
                // the caption below always wins on contrast.
                Positioned.fill(
                  bottom: tileWidth * 0.3,
                  child: Center(
                    child: AnimatedScale(
                      scale: _focused ? 1.08 : 1,
                      duration: Motion.base,
                      curve: Motion.springSoft,
                      child: AnimatedOpacity(
                        duration: Motion.fast,
                        opacity: _focused ? 0.55 : 1,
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
                // A quiet live tally in the corner.
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.ink.withValues(alpha: 0.42),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                    child: const LiveDot(),
                  ),
                ),
                if (widget.showNumber && channel.number != null)
                  Positioned(
                    top: 8,
                    right: 9,
                    child: AnimatedContainer(
                      duration: Motion.base,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.ink.withValues(alpha: 0.52),
                        borderRadius: BorderRadius.circular(Radii.pill),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Text(
                        tileWidth >= 150
                            ? 'CH ${channel.number}'
                            : '${channel.number}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                          fontFeatures: [FontFeature.tabularFigures()],
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                // Focus state: the artwork lifts and a play button appears.
                Center(
                  child: AnimatedScale(
                    scale: _focused ? 1 : 0.78,
                    duration: Motion.base,
                    curve: Motion.spring,
                    child: AnimatedOpacity(
                      duration: Motion.fast,
                      opacity: _focused ? 1 : 0,
                      child: Container(
                        width: playSize,
                        height: playSize,
                        decoration: BoxDecoration(
                          gradient: AppColors.paperGradient,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.34),
                              blurRadius: 20,
                              spreadRadius: 1,
                            ),
                            ...Elevation.card,
                          ],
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
                // Caption over a scrim, printed directly on the artwork.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(11, 20, 11, 9),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xE607080A)],
                      ),
                    ),
                    child: AnimatedOpacity(
                      duration: Motion.fast,
                      opacity: _focused ? 0 : 1,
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
                              letterSpacing: 0,
                              color: AppColors.textPrimary,
                              height: 1.2,
                            ),
                          ),
                          if (showMeta &&
                              widget.categoryName != null &&
                              widget.categoryName!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              widget.categoryName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.3,
                                color: AppColors.textMuted,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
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
        scale: 1.03,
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
          gradient: AppColors.surfaceLift,
          borderRadius: BorderRadius.circular(Radii.lg),
          border: Border.all(color: AppColors.border),
        ),
      ),
    );
    if (width != null) return SizedBox(width: width, child: tile);
    return tile;
  }
}
