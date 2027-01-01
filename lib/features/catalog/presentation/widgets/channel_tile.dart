import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/channel_identity.dart';
import '../../../../core/widgets/channel_logo.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../domain/entities/channel.dart';

/// Artwork-first 16:9 borderless broadcast tile modeled after flagship TV apps
/// (Apple TV / Plex / YouTube TV).
///
/// The channel mark sits centered on a rich tonal stage with zero wireframe
/// borders; title and channel metadata rest cleanly underneath.
class ChannelTile extends StatelessWidget {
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

  Widget _buildBody(
    BuildContext context,
    AirlitColors colors,
    bool isDark,
    Color stageTint,
    double tileWidth,
  ) {
    final number = channel.number;
    final hasCategory = categoryName != null && categoryName!.isNotEmpty;
    final stageHeight = tileWidth * 9 / 16;
    final showLongNumber = tileWidth >= 150;
    final numberText = number == null
        ? null
        : (showLongNumber ? 'CH $number' : '$number');

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChannelLogo(
          name: channel.name,
          logoUrl: channel.logoUrl,
          width: tileWidth,
          height: stageHeight,
          borderRadius: Radii.md,
          showPlate: channel.hasLogo,
          stageTint: stageTint,
          imagePaddingFactor: 0.16,
        ),
        const SizedBox(height: Space.sm),
        Text(
          channel.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: colors.textPrimary,
            height: 1.25,
          ),
        ),
        if (showNumber && numberText != null || hasCategory) ...[
          const SizedBox(height: 1),
          Row(
            children: [
              if (showNumber && numberText != null) ...[
                Text(
                  numberText,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: colors.textMuted,
                    height: 1.2,
                  ),
                ),
                if (hasCategory)
                  Text(
                    ' · ',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colors.textMuted,
                      height: 1.2,
                    ),
                  ),
              ],
              if (hasCategory)
                Flexible(
                  child: Text(
                    categoryName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w400,
                      color: colors.textMuted,
                      height: 1.2,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final identity = ChannelIdentity.palette(channel.name);
    final stageTint = isDark
        ? Color.lerp(colors.surfaceElevated, identity[0], 0.55)!
        : Color.lerp(const Color(0xFFFFFFFF), identity[1], 0.14)!;
    final number = channel.number;
    final hasCategory = categoryName != null && categoryName!.isNotEmpty;

    final explicitWidth = width;
    final tile = explicitWidth != null
        ? _buildBody(context, colors, isDark, stageTint, explicitWidth)
        : LayoutBuilder(
            builder: (context, constraints) => _buildBody(
              context,
              colors,
              isDark,
              stageTint,
              constraints.maxWidth.isFinite ? constraints.maxWidth : 180,
            ),
          );

    final content = GestureDetector(
      onLongPress: onLongPress,
      child: FocusableCard(
        onSelect: onSelect,
        autofocus: autofocus,
        focusNode: focusNode,
        borderRadius: Radii.md,
        semanticLabel:
            '${channel.name}${hasCategory ? ', $categoryName' : ''}${number != null ? ', channel $number' : ''}',
        child: tile,
      ),
    );

    if (explicitWidth != null) {
      return SizedBox(width: explicitWidth, child: content);
    }
    return content;
  }
}

/// Placeholder tile matching [ChannelTile]'s 16:9 artwork + caption proportions.
class ChannelTileSkeleton extends StatelessWidget {
  const ChannelTileSkeleton({super.key, this.width});

  final double? width;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(Radii.md),
            ),
          ),
        ),
        const SizedBox(height: Space.sm),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            borderRadius: BorderRadius.circular(Radii.xs),
          ),
          child: const SizedBox(width: 96, height: 12),
        ),
      ],
    );
    if (width != null) return SizedBox(width: width, child: body);
    return body;
  }
}
