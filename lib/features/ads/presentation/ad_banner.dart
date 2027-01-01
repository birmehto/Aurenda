import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../application/ad_providers.dart';

/// Compact, strictly non-interruptive anchored banner that stays collapsed
/// until loaded, reveals without abrupt jumps, and lets viewers hide it for
/// the current session.
class AdBanner extends ConsumerStatefulWidget {
  const AdBanner({super.key, this.placement = 'screen', this.padding});

  final String placement;
  final EdgeInsetsGeometry? padding;

  @override
  ConsumerState<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends ConsumerState<AdBanner> {
  static const Duration _retryDelay = Duration(seconds: 30);
  static const int _maxRetries = 2;

  BannerAd? _banner;
  AdSize? _loadedSize;
  String? _signature;
  Timer? _retryTimer;
  int _loadGeneration = 0;
  int _retryCount = 0;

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
    if (_retryCount >= _maxRetries) return;
    _retryCount++;
    _retryTimer?.cancel();
    _retryTimer = Timer(_retryDelay * _retryCount, () {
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
    _loadedSize = null;
    previous?.dispose();
    if (mounted && previous != null) setState(() {});

    final width = maxWidth.floor();
    if (width < 320) return;

    final AdSize size = width >= 468
        ? AdSize.getInlineAdaptiveBannerAdSize(width, 60)
        : AdSize.banner;

    final service = ref.read(adServiceProvider);
    final banner = BannerAd(
      size: size,
      adUnitId: service.bannerUnitId,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) async {
          if (!mounted || generation != _loadGeneration || ad is! BannerAd) {
            ad.dispose();
            return;
          }
          final platformSize = await ad.getPlatformAdSize();
          if (!mounted || generation != _loadGeneration) {
            ad.dispose();
            return;
          }
          final resolved =
              platformSize != null &&
                  platformSize.width > 0 &&
                  platformSize.height > 0
              ? platformSize
              : ad.size;
          _retryCount = 0;
          setState(() {
            _banner = ad;
            _loadedSize = resolved;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (!mounted || generation != _loadGeneration) return;
          if (_banner != null) {
            setState(() {
              _banner = null;
              _loadedSize = null;
            });
          }
          _scheduleRetry(orientation: orientation, maxWidth: maxWidth);
        },
      ),
    );

    try {
      await banner.load();
    } catch (error) {
      banner.dispose();
      if (mounted && generation == _loadGeneration) {
        _scheduleRetry(orientation: orientation, maxWidth: maxWidth);
      }
    }
  }

  void _dismissForSession() {
    _retryTimer?.cancel();
    _loadGeneration++;
    _banner?.dispose();
    _banner = null;
    _loadedSize = null;
    _signature = null;
    ref
        .read(dismissedBannerPlacementsProvider.notifier)
        .dismiss(widget.placement);
  }

  @override
  Widget build(BuildContext context) {
    final supported = ref.watch(adsSupportedProvider);
    final bannerEnabled = ref.watch(
      adConfigProvider.select((config) => config.bannerEnabled),
    );
    final dismissed = ref.watch(
      dismissedBannerPlacementsProvider.select(
        (items) => items.contains(widget.placement),
      ),
    );
    final tooShort = MediaQuery.sizeOf(context).height < 520;
    if (!supported || !bannerEnabled || dismissed || tooShort) {
      return const SizedBox.shrink();
    }

    final colors = context.colors;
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
              final adSize = _loadedSize ?? banner?.size;
              final show = banner != null && adSize != null;

              return !show
                  ? const SizedBox.shrink()
                  : Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: colors.background,
                        border: Border(
                          top: BorderSide(
                            color: colors.border.withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              Space.md,
                              Space.xs,
                              Space.xs,
                              2,
                            ),
                            child: Row(
                              children: [
                                Text(
                                  'Ad',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: colors.textMuted,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Sponsored',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 10.5,
                                      color: colors.textMuted,
                                    ),
                                  ),
                                ),
                                Semantics(
                                  button: true,
                                  label: 'Hide ad strip',
                                  child: InkWell(
                                    onTap: _dismissForSession,
                                    borderRadius: BorderRadius.circular(
                                      Radii.xs,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: Space.sm,
                                        vertical: 2,
                                      ),
                                      child: Text(
                                        'Hide',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color: colors.textMuted,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: Space.sm),
                            child: SizedBox(
                              width: adSize.width.toDouble(),
                              height: adSize.height.toDouble(),
                              child: AdWidget(ad: banner),
                            ),
                          ),
                        ],
                      ),
                    );
            },
          ),
        );
      },
    );
  }
}
