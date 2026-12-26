import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/theme/app_colors.dart';
import '../application/ad_providers.dart';

/// A responsive anchored banner that stays collapsed until an ad has loaded or
/// the platform/device has no ads enabled.
///
/// Only loads or reloads while its route is visible and active, preventing
/// offstage tabs inside `indexedStack` from spawning WebViews while the video
/// player is open and rotating the screen.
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
  static const Duration _retryDelay = Duration(seconds: 25);

  BannerAd? _banner;
  String? _signature;
  Timer? _retryTimer;
  int _loadGeneration = 0;

  @override
  void dispose() {
    _retryTimer?.cancel();
    _loadGeneration++;
    _banner?.dispose();
    _banner = null;
    super.dispose();
  }

  void _scheduleRetry({
    required Orientation orientation,
    required double maxWidth,
  }) {
    _retryTimer?.cancel();
    _retryTimer = Timer(_retryDelay, () {
      if (!mounted) return;
      final isVisible =
          TickerMode.valuesOf(context).enabled &&
          (ModalRoute.of(context)?.isCurrent ?? true);
      if (!isVisible) return;
      _resolveSize(orientation: orientation, maxWidth: maxWidth);
    });
  }

  Future<void> _resolveSize({
    required Orientation orientation,
    required double maxWidth,
  }) async {
    _retryTimer?.cancel();
    final generation = ++_loadGeneration;
    final previous = _banner;
    _banner = null;
    previous?.dispose();
    if (mounted && previous != null) setState(() {});

    final width = maxWidth.floor();
    if (width <= 0) return;

    if (width < 320) return;
    // Keep the anchored strip compact (~50–60dp) so it never crowds content
    // or overwhelms the bottom navigation bar.
    final AdSize size = width >= 468
        ? AdSize.getInlineAdaptiveBannerAdSize(width, 60)
        : AdSize.banner;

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
          if (_banner != null) setState(() => _banner = null);
          _logger.debug('Banner ad failed to load', error.message);
          _scheduleRetry(orientation: orientation, maxWidth: maxWidth);
        },
      ),
    );

    try {
      await banner.load();
    } catch (error) {
      banner.dispose();
      _logger.debug('Banner ad request threw', error);
      if (mounted && generation == _loadGeneration) {
        _scheduleRetry(orientation: orientation, maxWidth: maxWidth);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final supported = ref.watch(adsSupportedProvider);
    if (!supported) return const SizedBox.shrink();

    final service = ref.watch(adServiceProvider);
    final padding = widget.padding ?? EdgeInsets.zero;
    final routeIsCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    final active = TickerMode.valuesOf(context).enabled && routeIsCurrent;

    return ValueListenableBuilder<bool>(
      valueListenable: service.ready,
      builder: (context, ready, _) {
        if (!ready) return const SizedBox.shrink();

        return Padding(
          padding: padding,
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (active) {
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
              }

              final banner = _banner;
              if (banner == null) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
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
