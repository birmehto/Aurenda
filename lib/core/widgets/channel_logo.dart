import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../utils/channel_identity.dart';

/// A logo image with a designed monogram fallback. SVG logos are supported
/// because many IPTV providers publish vector artwork.
class ChannelLogo extends StatelessWidget {
  const ChannelLogo({
    super.key,
    required this.name,
    this.logoUrl,
    this.size = 56,
    this.showPlate = false,
    this.lightPlate = false,
  });

  final String name;
  final String? logoUrl;
  final double size;
  final bool showPlate;

  /// Uses a light plate so dark artwork stays legible on a video or tile.
  final bool lightPlate;

  @override
  Widget build(BuildContext context) {
    final logo = _logo(context);
    if (showPlate) {
      return Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.12),
        decoration: BoxDecoration(
          color: lightPlate ? AppColors.logoPlate : AppColors.logoPlateDark,
          borderRadius: BorderRadius.circular(size * 0.18),
          border: Border.all(
            color: lightPlate
                ? Colors.black.withValues(alpha: 0.08)
                : AppColors.border,
          ),
          boxShadow: lightPlate
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: logo,
      );
    }
    return SizedBox(width: size, height: size, child: logo);
  }

  Widget _logo(BuildContext context) {
    final url = logoUrl?.trim();
    if (url == null || url.isEmpty) return Monogram(name: name, size: size);

    final isSvg =
        Uri.tryParse(url)?.path.toLowerCase().endsWith('.svg') ??
        url.toLowerCase().endsWith('.svg');
    final cacheWidth = (size * MediaQuery.devicePixelRatioOf(context)).round();

    // Both layers are pinned to the frame: a logo whose artwork is wider than
    // the plate is scaled to fit instead of bleeding over the rounded edge.
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.12),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Monogram(name: name, size: size),
          if (isSvg)
            SvgPicture.network(
              url,
              fit: BoxFit.contain,
              placeholderBuilder: (_) => const SizedBox.shrink(),
            )
          else
            CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.contain,
              memCacheWidth: cacheWidth > 0 ? cacheWidth : null,
              fadeInDuration: const Duration(milliseconds: 160),
              fadeOutDuration: const Duration(milliseconds: 100),
              filterQuality: FilterQuality.medium,
              errorWidget: (_, _, _) => const SizedBox.shrink(),
              placeholder: (_, _) => const SizedBox.shrink(),
            ),
        ],
      ),
    );
  }
}

class Monogram extends StatelessWidget {
  const Monogram({
    super.key,
    required this.name,
    this.size = 56,
    this.muted = false,
  });

  final String name;
  final double size;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final colors = ChannelIdentity.palette(name);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: muted ? AppColors.surfaceHigh : colors[0],
        borderRadius: BorderRadius.circular(size * 0.2),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Text(
        ChannelIdentity.initials(name),
        style: TextStyle(
          fontFamily: 'Sora',
          fontSize: size * 0.32,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.4,
          color: muted
              ? AppColors.textMuted
              : Color.lerp(colors[1], Colors.white, 0.4),
        ),
      ),
    );
  }
}

/// A bare on-air tally for dense grids, where the label would only repeat
/// what the screen already says.
class LiveDot extends StatelessWidget {
  const LiveDot({super.key, this.size = 6});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.live,
        shape: BoxShape.circle,
      ),
    );
  }
}

/// Small live indicator used on cards and the hero. The red dot carries the
/// meaning; the label is quiet text rather than a black pill.
class LiveBadge extends StatelessWidget {
  const LiveBadge({super.key, this.compact = false, this.label = 'LIVE'});

  final bool compact;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 5 : 6,
          height: compact ? 5 : 6,
          decoration: const BoxDecoration(
            color: AppColors.live,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: compact ? 5 : 6),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: compact ? 9 : 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
            color: AppColors.textPrimary,
            height: 1,
          ),
        ),
      ],
    );
  }
}
