import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/channel_identity.dart';
import '../../../../core/widgets/channel_logo.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../domain/entities/channel.dart';

/// Sleek broadcast directory row with a 16:10 artwork thumbnail, bold title,
/// tabular channel number, and accessible favourite toggle.
class ChannelRow extends StatelessWidget {
  const ChannelRow({
    super.key,
    required this.channel,
    required this.onSelect,
    this.categoryName,
    this.showNumber = true,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.onLongPress,
    this.autofocus = false,
    this.focusNode,
    this.trailing,
  });

  final Channel channel;
  final VoidCallback onSelect;
  final String? categoryName;
  final bool showNumber;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onLongPress;
  final bool autofocus;
  final FocusNode? focusNode;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.brightness == Brightness.dark;
    final accent = context.accentColor;
    final number = channel.number;
    final hasMeta = categoryName != null && categoryName!.isNotEmpty;
    final identity = ChannelIdentity.palette(channel.name);
    final stageTint = isDark
        ? Color.lerp(colors.surfaceElevated, identity[0], 0.45)!
        : Color.lerp(colors.surfaceElevated, identity[1], 0.12)!;

    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onLongPress: onLongPress,
            child: FocusableCard(
              onSelect: onSelect,
              autofocus: autofocus,
              focusNode: focusNode,
              borderRadius: Radii.sm,
              semanticLabel:
                  '${channel.name}${hasMeta ? ', $categoryName' : ''}${showNumber && number != null ? ', channel $number' : ''}',
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  Space.lg,
                  Space.sm + 2,
                  trailing != null || onToggleFavorite != null
                      ? Space.sm
                      : Space.lg,
                  Space.sm + 2,
                ),
                child: Row(
                  children: [
                    ChannelLogo(
                      name: channel.name,
                      logoUrl: channel.logoUrl,
                      width: 60,
                      height: 38,
                      borderRadius: Radii.sm,
                      showPlate: channel.hasLogo,
                      stageTint: stageTint,
                      imagePaddingFactor: 0.15,
                    ),
                    const SizedBox(width: Space.md + 2),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            channel.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: colors.textPrimary,
                              height: 1.25,
                            ),
                          ),
                          if (hasMeta || (showNumber && number != null)) ...[
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                if (showNumber && number != null) ...[
                                  Text(
                                    '$number',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: colors.textMuted,
                                    ),
                                  ),
                                  if (hasMeta)
                                    Text(
                                      ' · ',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: colors.textMuted,
                                      ),
                                    ),
                                ],
                                if (hasMeta)
                                  Flexible(
                                    child: Text(
                                      categoryName!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 12,
                                        color: colors.textMuted,
                                        height: 1.2,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (trailing != null)
          Padding(
            padding: const EdgeInsets.only(right: Space.md),
            child: trailing!,
          )
        else if (onToggleFavorite != null)
          Padding(
            padding: const EdgeInsets.only(right: Space.xs),
            child: IconButton(
              onPressed: onToggleFavorite,
              tooltip: isFavorite
                  ? 'Remove ${channel.name} from saved'
                  : 'Save ${channel.name}',
              icon: Icon(
                isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                size: 20,
                color: isFavorite ? accent : colors.textMuted,
              ),
            ),
          ),
      ],
    );
  }
}
