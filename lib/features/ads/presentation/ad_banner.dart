import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/theme/app_colors.dart';
import '../application/ad_providers.dart';

/// A responsive anchored banner that stays collapsed until an ad has loaded or
/// the platform/device has no ads enabled. It also waits for UMP consent via
/// [AdService.ready] before issuing any request.
class AdBanner extends ConsumerStatefulWidget {
  const AdBanner({super.key, this.placement = 'screen', this.padding});

  /// Used in diagnostics logs to distinguish placements.
  final String placement;

  /// Optional outer padding applied before the banner width is measured.
  final EdgeInsetsGeometry? padding;

  @override
  ConsumerState<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends ConsumerState<AdBanner> {
  static const _logger = AppLogger('ads');

  BannerAd? _banner;
  String? _signature;
  int _loadGeneration = 0;

  @override
  void dispose() {
    _loadGeneration++;
    _banner?.dispose();
    _banner = null;
    super.dispose();
  }

  Future<void> _resolveSize({
    required Orientation orientation,
    required double maxWidth,
  }) async {
    final generation = ++_loadGeneration;
    _banner?.dispose();
    _banner = null;
    if (mounted) setState(() {});

    final width = maxWidth.floor();
    if (width <= 0) return;

    AdSize? size;
    try {
      size = await AdSize.getLargeAnchoredAdaptiveBannerAdSizeWithOrientation(
        orientation,
        width,
      );
    } catch (error) {
      _logger.debug('Adaptive banner size unavailable', error);
    }
    if (!mounted || generation != _loadGeneration) return;

    if (size == null) {
      if (width < 320) return;
      size = AdSize.banner;
    }

    final service = ref.read(adServiceProvider);
    final banner = BannerAd(
      size: size,
      adUnitId: service.bannerUnitId,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted || generation != _loadGeneration) {
            ad.dispose();
            return;
          }
          if (ad is! BannerAd) {
            ad.dispose();
            return;
          }
          setState(() => _banner = ad);
          _logger.debug('Banner ad loaded', widget.placement);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (!mounted || generation != _loadGeneration) return;
          setState(() => _banner = null);
          _logger.debug('Banner ad failed to load', error.message);
        },
      ),
    );

    try {
      await banner.load();
    } catch (error) {
      banner.dispose();
      _logger.debug('Banner ad request threw', error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final supported = ref.watch(adsSupportedProvider);
    if (!supported) return const SizedBox.shrink();

    final service = ref.watch(adServiceProvider);
    final padding = widget.padding ?? EdgeInsets.zero;

    return ValueListenableBuilder<bool>(
      valueListenable: service.ready,
      builder: (context, ready, _) {
        if (!ready) return const SizedBox.shrink();

        return Padding(
          padding: padding,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final orientation = MediaQuery.orientationOf(context);
              final signature =
                  '${constraints.maxWidth.floor()}:${orientation.name}';
              if (_signature != signature) {
                _signature = signature;
                final width = constraints.maxWidth;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  _resolveSize(orientation: orientation, maxWidth: width);
                });
              }

              final banner = _banner;
              if (banner == null) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                alignment: Alignment.center,
                child: SizedBox(
                  width: banner.size.width.toDouble(),
                  height: banner.size.height.toDouble(),
                  child: AdWidget(ad: banner),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
