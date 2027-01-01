import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';
import '../utils/channel_identity.dart';

enum _LogoPlateTone { auto, dark, light }

/// Caches ink polarity for transparent PNG logos (e.g. white-only logos such
/// as 9X Jalwa) so they stay legible in both Light and Dark themes without
/// re-sampling pixels on every rebuild. Bounded to avoid unbounded growth on
/// very large playlists.
const int _maxPlateToneEntries = 300;
final Map<String, _LogoPlateTone> _plateToneCache = {};
final Map<String, Future<_LogoPlateTone>> _inflightSamples = {};

void _storePlateTone(String url, _LogoPlateTone tone) {
  if (_plateToneCache.length >= _maxPlateToneEntries) {
    _plateToneCache.remove(_plateToneCache.keys.first);
  }
  _plateToneCache[url] = tone;
}

int _bucketCacheWidth(double logicalWidth, double devicePixelRatio) {
  final target = logicalWidth * devicePixelRatio;
  if (target <= 192) return 192;
  if (target <= 384) return 384;
  return 512;
}

Future<_LogoPlateTone> _samplePlateTone(
  String url,
  ImageProvider imageProvider,
) async {
  final cached = _plateToneCache[url];
  if (cached != null) return cached;
  final completer = Completer<_LogoPlateTone>();
  final resized = ResizeImage(imageProvider, width: 16, height: 16);
  final stream = resized.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) async {
      stream.removeListener(listener);
      // Clone the frame handle before awaiting so we never dispose a frame
      // owned by Flutter's shared ImageCache.
      final image = info.image.clone();
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        if (data == null) {
          if (!completer.isCompleted) completer.complete(_LogoPlateTone.auto);
          return;
        }
        final bytes = data.buffer.asUint8List();
        var opaque = 0;
        var transparent = 0;
        var lumSum = 0.0;
        for (var i = 0; i < bytes.length; i += 4) {
          final a = bytes[i + 3];
          if (a < 64) {
            transparent++;
            continue;
          }
          if (a < 128) continue;
          opaque++;
          final r = bytes[i] / 255.0;
          final g = bytes[i + 1] / 255.0;
          final b = bytes[i + 2] / 255.0;
          lumSum += 0.2126 * r + 0.7152 * g + 0.0722 * b;
        }
        final total = opaque + transparent;
        if (total == 0 || opaque == 0 || transparent / total < 0.12) {
          completer.complete(_LogoPlateTone.auto);
          return;
        }
        final avgLum = lumSum / opaque;
        if (avgLum >= 0.76) {
          completer.complete(_LogoPlateTone.dark);
        } else if (avgLum <= 0.22) {
          completer.complete(_LogoPlateTone.light);
        } else {
          completer.complete(_LogoPlateTone.auto);
        }
      } catch (_) {
        if (!completer.isCompleted) completer.complete(_LogoPlateTone.auto);
      } finally {
        image.dispose();
      }
    },
    onError: (_, _) {
      stream.removeListener(listener);
      if (!completer.isCompleted) completer.complete(_LogoPlateTone.auto);
    },
  );
  stream.addListener(listener);
  final tone = await completer.future;
  _storePlateTone(url, tone);
  return tone;
}

/// Channel artwork logo or rectangular broadcast stage with automatic ink
/// polarity detection for transparent logos and a rich tinted monogram fallback.
class ChannelLogo extends StatelessWidget {
  const ChannelLogo({
    super.key,
    required this.name,
    this.logoUrl,
    this.size = 44,
    this.width,
    this.height,
    this.borderRadius = Radii.sm,
    this.showPlate = false,
    this.lightPlate = false,
    this.onDarkSurface = false,
    this.stageTint,
    this.imagePaddingFactor = 0.12,
  });

  final String name;
  final String? logoUrl;
  final double size;
  final double? width;
  final double? height;
  final double borderRadius;
  final bool showPlate;
  final bool lightPlate;
  final bool onDarkSurface;

  /// Optional custom backing tint for broadcast stages (`16:9` tiles, hero).
  /// Transparent white/black-ink logos automatically override this tint when
  /// needed so they never disappear.
  final Color? stageTint;
  final double imagePaddingFactor;

  @override
  Widget build(BuildContext context) {
    final w = width ?? size;
    final h = height ?? size;
    final url = logoUrl?.trim();
    if (url == null || url.isEmpty) {
      return Monogram(
        name: name,
        width: w,
        height: h,
        borderRadius: borderRadius,
        onDarkSurface: onDarkSurface,
      );
    }

    final isSvg =
        Uri.tryParse(url)?.path.toLowerCase().endsWith('.svg') ??
        url.toLowerCase().endsWith('.svg');
    final cacheWidth = _bucketCacheWidth(
      w,
      MediaQuery.devicePixelRatioOf(context),
    );

    if (isSvg) {
      return SizedBox(
        width: w,
        height: h,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Container(
            color: showPlate ? (stageTint ?? const Color(0xFF1A1B24)) : null,
            padding: EdgeInsets.all(
              (w < h ? w : h) * (showPlate ? imagePaddingFactor : 0),
            ),
            child: SvgPicture.network(
              url,
              fit: BoxFit.contain,
              placeholderBuilder: (_) => Monogram(
                name: name,
                width: w,
                height: h,
                borderRadius: borderRadius,
                onDarkSurface: onDarkSurface,
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: w,
      height: h,
      child: CachedNetworkImage(
        imageUrl: url,
        memCacheWidth: cacheWidth > 0 ? cacheWidth : null,
        fadeInDuration: Motion.instant,
        fadeOutDuration: Duration.zero,
        filterQuality: FilterQuality.low,
        imageBuilder: (context, imageProvider) => _AdaptiveLogoPlate(
          url: url,
          imageProvider: imageProvider,
          width: w,
          height: h,
          borderRadius: borderRadius,
          showPlate: showPlate,
          lightPlate: lightPlate,
          onDarkSurface: onDarkSurface,
          stageTint: stageTint,
          imagePaddingFactor: imagePaddingFactor,
        ),
        placeholder: (_, _) => Monogram(
          name: name,
          width: w,
          height: h,
          borderRadius: borderRadius,
          onDarkSurface: onDarkSurface,
        ),
        errorWidget: (_, _, _) => Monogram(
          name: name,
          width: w,
          height: h,
          borderRadius: borderRadius,
          onDarkSurface: onDarkSurface,
        ),
      ),
    );
  }
}

class _AdaptiveLogoPlate extends StatefulWidget {
  const _AdaptiveLogoPlate({
    required this.url,
    required this.imageProvider,
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.showPlate,
    required this.lightPlate,
    required this.onDarkSurface,
    required this.stageTint,
    required this.imagePaddingFactor,
  });

  final String url;
  final ImageProvider imageProvider;
  final double width;
  final double height;
  final double borderRadius;
  final bool showPlate;
  final bool lightPlate;
  final bool onDarkSurface;
  final Color? stageTint;
  final double imagePaddingFactor;

  @override
  State<_AdaptiveLogoPlate> createState() => _AdaptiveLogoPlateState();
}

class _AdaptiveLogoPlateState extends State<_AdaptiveLogoPlate> {
  _LogoPlateTone _tone = _LogoPlateTone.auto;

  @override
  void initState() {
    super.initState();
    _loadTone();
  }

  @override
  void didUpdateWidget(_AdaptiveLogoPlate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _loadTone();
  }

  void _loadTone() {
    if (!widget.showPlate || widget.lightPlate) return;
    final cached = _plateToneCache[widget.url];
    if (cached != null) {
      _tone = cached;
      return;
    }
    final inflight = _inflightSamples.putIfAbsent(
      widget.url,
      () => _samplePlateTone(widget.url, widget.imageProvider),
    );
    inflight.then((tone) {
      _inflightSamples.remove(widget.url);
      if (mounted && _tone != tone) {
        setState(() => _tone = tone);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final child = Image(
      image: widget.imageProvider,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.low,
    );
    if (!widget.showPlate) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: child,
        ),
      );
    }

    final isDark =
        widget.onDarkSurface || context.brightness == Brightness.dark;
    final useLight = widget.lightPlate || _tone == _LogoPlateTone.light;
    final useDark = !widget.lightPlate && _tone == _LogoPlateTone.dark;
    final plateColor = useLight
        ? const Color(0xFFF0F0F5)
        : useDark
        ? const Color(0xFF1D1E26)
        : (widget.stageTint ??
              (isDark ? const Color(0xFF191A22) : const Color(0xFFE9E9F0)));

    final shortest = widget.width < widget.height
        ? widget.width
        : widget.height;
    return Container(
      width: widget.width,
      height: widget.height,
      padding: EdgeInsets.symmetric(
        horizontal: widget.width * widget.imagePaddingFactor,
        vertical: shortest * widget.imagePaddingFactor,
      ),
      decoration: BoxDecoration(
        color: plateColor,
        borderRadius: BorderRadius.circular(widget.borderRadius),
      ),
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Radii.xs),
          child: child,
        ),
      ),
    );
  }
}

class Monogram extends StatelessWidget {
  const Monogram({
    super.key,
    required this.name,
    this.size = 44,
    this.width,
    this.height,
    this.borderRadius = Radii.sm,
    this.muted = false,
    this.onDarkSurface = false,
  });

  final String name;
  final double size;
  final double? width;
  final double? height;
  final double borderRadius;
  final bool muted;
  final bool onDarkSurface;

  @override
  Widget build(BuildContext context) {
    final w = width ?? size;
    final h = height ?? size;
    final shortest = w < h ? w : h;
    final colors = onDarkSurface ? AirlitColors.dark : context.colors;
    final identity = ChannelIdentity.palette(name);
    final isDark = onDarkSurface || context.brightness == Brightness.dark;
    final bg = muted
        ? colors.surfaceHigh
        : (isDark ? identity[0] : Color.lerp(identity[1], Colors.white, 0.78)!);
    final fg = muted
        ? colors.textMuted
        : (isDark
              ? Color.lerp(identity[1], Colors.white, 0.30)!
              : Color.lerp(identity[0], Colors.black, 0.12)!);
    return Container(
      width: w,
      height: h,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Text(
        ChannelIdentity.initials(name),
        style: TextStyle(
          fontFamily: 'Sora',
          fontSize: (shortest * 0.34).clamp(11.0, 34.0),
          fontWeight: FontWeight.w600,
          letterSpacing: -0.5,
          color: fg,
        ),
      ),
    );
  }
}

/// Crisp live broadcast indicator pairing a red dot with text.
class LiveBadge extends StatelessWidget {
  const LiveBadge({
    super.key,
    this.compact = false,
    this.label = 'LIVE',
    this.onDarkSurface = false,
  });

  final bool compact;
  final String label;
  final bool onDarkSurface;

  @override
  Widget build(BuildContext context) {
    final colors = onDarkSurface ? AirlitColors.dark : context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 6 : 7,
          height: compact ? 6 : 7,
          decoration: BoxDecoration(color: colors.live, shape: BoxShape.circle),
        ),
        SizedBox(width: compact ? 5 : 6),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: compact ? 10.5 : 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: colors.textPrimary,
            height: 1,
          ),
        ),
      ],
    );
  }
}
