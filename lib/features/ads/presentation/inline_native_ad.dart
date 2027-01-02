import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../application/ad_providers.dart';

/// Scroll-with-content native sponsored ad rendered with Google Mobile Ads'
/// built-in [NativeTemplateStyle] (`TemplateType.small`) and styled flatly to
/// match Airlit's active Light or Dark surface and accent tokens.
class InlineNativeAd extends ConsumerStatefulWidget {
  const InlineNativeAd({
    super.key,
    this.placement = 'inline',
    this.padding = EdgeInsets.zero,
  });

  final String placement;
  final EdgeInsetsGeometry padding;

  @override
  ConsumerState<InlineNativeAd> createState() => _InlineNativeAdState();
}

class _InlineNativeAdState extends ConsumerState<InlineNativeAd> {
  static const Duration _retryDelay = Duration(seconds: 35);
  static const int _maxRetries = 2;

  NativeAd? _ad;
  String? _styleKey;
  Timer? _retryTimer;
  Timer? _loadTimeout;
  int _generation = 0;
  int _retryCount = 0;
  bool _loading = false;
  bool _loaded = false;
  bool _exhausted = false;

  @override
  void dispose() {
    _retryTimer?.cancel();
    _loadTimeout?.cancel();
    _generation++;
    _ad?.dispose();
    _ad = null;
    super.dispose();
  }

  void _scheduleRetry(
    AppPalette palette,
    Brightness brightness,
    AirlitColors colors,
  ) {
    if (_retryCount >= _maxRetries) {
      _exhausted = true;
      return;
    }
    _retryCount++;
    _retryTimer?.cancel();
    _retryTimer = Timer(_retryDelay * _retryCount, () {
      if (!mounted) return;
      final active =
          TickerMode.valuesOf(context).enabled &&
          (ModalRoute.of(context)?.isCurrent ?? true);
      if (!active) return;
      _loadAd(palette, brightness, colors);
    });
  }

  Future<void> _loadAd(
    AppPalette palette,
    Brightness brightness,
    AirlitColors colors,
  ) async {
    _retryTimer?.cancel();
    _loadTimeout?.cancel();
    final generation = ++_generation;
    final previous = _ad;
    final wasVisible = _loaded || previous != null;
    final nextStyleKey = '${palette.name}:${brightness.name}';
    if (_styleKey != null && _styleKey != nextStyleKey) {
      _retryCount = 0;
      _exhausted = false;
    }
    _styleKey = nextStyleKey;
    _loading = true;
    if (wasVisible && mounted) {
      setState(() {
        _ad = null;
        _loaded = false;
      });
    } else {
      _ad = null;
      _loaded = false;
    }
    if (previous != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    }

    final service = ref.read(adServiceProvider);
    final unitId = service.nativeUnitId.trim();
    if (unitId.isEmpty) {
      _loading = false;
      _exhausted = true;
      return;
    }

    final nativeAd = NativeAd(
      adUnitId: unitId,
      request: const AdRequest(),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
        mainBackgroundColor: colors.surface,
        cornerRadius: Radii.sm,
        callToActionTextStyle: NativeTemplateTextStyle(
          textColor: palette.onButton,
          backgroundColor: palette.buttonFor(brightness),
          style: NativeTemplateFontStyle.bold,
          size: 12.5,
        ),
        primaryTextStyle: NativeTemplateTextStyle(
          textColor: colors.textPrimary,
          backgroundColor: colors.surface,
          style: NativeTemplateFontStyle.bold,
          size: 13.5,
        ),
        secondaryTextStyle: NativeTemplateTextStyle(
          textColor: colors.textSecondary,
          backgroundColor: colors.surface,
          style: NativeTemplateFontStyle.normal,
          size: 12,
        ),
        tertiaryTextStyle: NativeTemplateTextStyle(
          textColor: colors.textMuted,
          backgroundColor: colors.surface,
          style: NativeTemplateFontStyle.normal,
          size: 11,
        ),
      ),
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          if (!mounted || generation != _generation || ad is! NativeAd) {
            ad.dispose();
            return;
          }
          _loadTimeout?.cancel();
          _loading = false;
          _retryCount = 0;
          _exhausted = false;
          setState(() {
            _ad = ad;
            _loaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (!mounted || generation != _generation) return;
          _loadTimeout?.cancel();
          _loading = false;
          if (_loaded || _ad != null) {
            setState(() {
              _ad = null;
              _loaded = false;
            });
          }
          _scheduleRetry(palette, brightness, colors);
        },
      ),
    );

    _loadTimeout = Timer(const Duration(seconds: 15), () {
      if (!mounted || generation != _generation || _loaded) return;
      _generation++;
      _loading = false;
      nativeAd.dispose();
      _scheduleRetry(palette, brightness, colors);
    });

    try {
      await nativeAd.load();
    } catch (error) {
      _loadTimeout?.cancel();
      nativeAd.dispose();
      _loading = false;
      if (mounted && generation == _generation) {
        _scheduleRetry(palette, brightness, colors);
      }
    }
  }

  void _dismissForSession() {
    _retryTimer?.cancel();
    _loadTimeout?.cancel();
    _generation++;
    final previous = _ad;
    setState(() {
      _ad = null;
      _loaded = false;
      _loading = false;
      _exhausted = true;
    });
    if (previous != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    }
    ref
        .read(dismissedBannerPlacementsProvider.notifier)
        .dismiss(widget.placement);
  }

  @override
  Widget build(BuildContext context) {
    final supported = ref.watch(adsSupportedProvider);
    final nativeEnabled = ref.watch(
      adConfigProvider.select((config) => config.nativeEnabled),
    );
    final dismissed = ref.watch(
      dismissedBannerPlacementsProvider.select(
        (items) => items.contains(widget.placement),
      ),
    );
    if (!supported || !nativeEnabled || dismissed) {
      return const SizedBox.shrink();
    }

    final service = ref.watch(adServiceProvider);
    if (service.nativeUnitId.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    final palette = context.palette;
    final brightness = context.brightness;
    final colors = context.colors;
    final nextKey = '${palette.name}:${brightness.name}';
    final routeIsCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    final active = TickerMode.valuesOf(context).enabled && routeIsCurrent;

    return ValueListenableBuilder<bool>(
      valueListenable: service.ready,
      builder: (context, ready, _) {
        if (!ready) return const SizedBox.shrink();

        final styleChanged = _styleKey != null && _styleKey != nextKey;
        if (active &&
            ((!_loaded &&
                    !_loading &&
                    !_exhausted &&
                    _retryTimer?.isActive != true) ||
                styleChanged)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _loadAd(palette, brightness, colors);
          });
        }

        final ad = _ad;
        final show = _loaded && ad != null;

        return !show
            ? const SizedBox.shrink()
            : Padding(
                padding: widget.padding,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(Radii.lg),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          Space.md,
                          Space.sm,
                          Space.xs,
                          Space.xs,
                        ),
                        child: Row(
                          children: [
                            Text(
                              'Sponsored · Ad',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: colors.textMuted,
                              ),
                            ),
                            const Spacer(),
                            Semantics(
                              button: true,
                              label: 'Hide sponsored card',
                              child: InkWell(
                                onTap: _dismissForSession,
                                borderRadius: BorderRadius.circular(Radii.xs),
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
                      SizedBox(
                        height: 112,
                        width: double.infinity,
                        child: AdWidget(ad: ad),
                      ),
                      const SizedBox(height: Space.xs),
                    ],
                  ),
                ),
              );
      },
    );
  }
}
