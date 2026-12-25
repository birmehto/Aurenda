import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../core/logging/app_logger.dart';
import '../domain/ad_config.dart';

/// Owns Google Mobile Ads initialization, UMP consent and interstitial
/// preloading. Banners stay local to their widgets; this service coordinates
/// the shared SDK state and frequency-capped full-screen ads.
class AdService {
  AdService({
    this.config = AdConfig.fromEnvironment,
    this.policy = const AdImpressionPolicy(),
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  static const _logger = AppLogger('ads');

  final AdConfig config;
  final AdImpressionPolicy policy;
  final DateTime Function() _now;

  /// Flips to true once UMP allows ad requests and the SDK is initialized.
  /// Banners listen to this so no ad request can race ahead of consent.
  final ValueNotifier<bool> ready = ValueNotifier(false);

  Future<void>? _initFuture;
  Timer? _interstitialRetryTimer;
  bool _disposed = false;
  bool _sdkInitialized = false;
  bool _loadingInterstitial = false;
  InterstitialAd? _interstitial;
  DateTime? _lastInterstitialShown;
  int _opensSinceLastInterstitial = 0;

  static const Duration _interstitialRetryDelay = Duration(seconds: 30);

  bool get isReady => ready.value;
  String get bannerUnitId => config.bannerUnitId(defaultTargetPlatform);
  String get interstitialUnitId =>
      config.interstitialUnitId(defaultTargetPlatform);
  bool get usesTestUnits => config.usesTestUnits(defaultTargetPlatform);

  Future<void> initialize() {
    final existing = _initFuture;
    if (existing != null) return existing;
    final future = _initialize();
    _initFuture = future;
    return future;
  }

  Future<void> _initialize() async {
    if (!config.enabled || !config.isSupportedPlatform) return;
    try {
      await _requestConsent();
      await _startSdkIfConsentAllows();
    } catch (error, stack) {
      _logger.warn('Google Mobile Ads initialization failed', error: error);
      _logger.debug('Ad initialization stack', stack);
    }
  }

  Future<void> _requestConsent() async {
    final updated = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () {
        if (!updated.isCompleted) updated.complete();
      },
      (error) {
        _logger.debug('Consent info update failed', error.message);
        if (!updated.isCompleted) updated.complete();
      },
    );
    await updated.future.timeout(const Duration(seconds: 8), onTimeout: () {});

    try {
      await ConsentForm.loadAndShowConsentFormIfRequired((error) {
        if (error != null) {
          _logger.debug('Consent form error', error.message);
        }
      });
    } catch (error) {
      _logger.debug('Consent form unavailable', error);
    }
  }

  Future<void> _startSdkIfConsentAllows() async {
    if (_sdkInitialized || _disposed) return;
    var canRequestAds = false;
    try {
      canRequestAds = await ConsentInformation.instance.canRequestAds();
    } catch (error) {
      _logger.debug('Consent check failed', error);
    }
    if (!canRequestAds && !usesTestUnits) {
      _logger.info('Ads paused until consent is granted');
      return;
    }
    if (!canRequestAds && usesTestUnits) {
      _logger.info(
        'UMP consent unavailable; continuing with Google test units',
      );
    }
    if (_disposed) return;
    await MobileAds.instance.initialize();
    if (_disposed) return;
    _sdkInitialized = true;
    ready.value = true;
    _logger.info(
      'Google Mobile Ads initialized',
      detail:
          '${usesTestUnits ? 'test' : 'live'} units · ${defaultTargetPlatform.name}',
    );
    _preloadInterstitial();
  }

  void _scheduleInterstitialRetry() {
    if (_disposed || !_sdkInitialized || !config.enabled) return;
    _interstitialRetryTimer?.cancel();
    _interstitialRetryTimer = Timer(_interstitialRetryDelay, () {
      if (!_disposed) _preloadInterstitial();
    });
  }

  void _preloadInterstitial() {
    if (_disposed ||
        !_sdkInitialized ||
        !config.enabled ||
        _loadingInterstitial ||
        _interstitial != null) {
      return;
    }
    final unitId = interstitialUnitId;
    if (unitId.isEmpty) return;
    _interstitialRetryTimer?.cancel();
    _loadingInterstitial = true;
    unawaited(
      InterstitialAd.load(
        adUnitId: unitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _loadingInterstitial = false;
            if (!_sdkInitialized || _disposed) {
              ad.dispose();
              return;
            }
            _interstitial = ad;
            _logger.debug('Interstitial ad loaded');
          },
          onAdFailedToLoad: (error) {
            _loadingInterstitial = false;
            _logger.debug('Interstitial ad failed to load', error.message);
            _scheduleInterstitialRetry();
          },
        ),
      ).catchError((Object error) {
        _loadingInterstitial = false;
        _logger.debug('Interstitial ad request failed', error);
        _scheduleInterstitialRetry();
      }),
    );
  }

  /// Called when a channel is about to open. Shows a preloaded interstitial
  /// only after the session threshold and time cap allow it, and waits for the
  /// ad to be dismissed so navigation happens afterwards. Any failure fails
  /// open to normal playback.
  Future<void> maybeShowInterstitial() async {
    if (!_sdkInitialized || !config.enabled) return;
    _opensSinceLastInterstitial++;
    final ad = _interstitial;
    if (ad == null) {
      _preloadInterstitial();
      return;
    }
    final now = _now();
    if (!policy.shouldShowInterstitial(
      opensSinceLastInterstitial: _opensSinceLastInterstitial,
      lastShownAt: _lastInterstitialShown,
      now: now,
    )) {
      return;
    }

    final dismissed = Completer<void>();
    void finish() {
      if (!dismissed.isCompleted) dismissed.complete();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
      onAdShowedFullScreenContent: (ad) {
        _logger.info('Interstitial ad shown');
      },
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitial = null;
        _preloadInterstitial();
        finish();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _logger.debug('Interstitial ad failed to show', error.message);
        ad.dispose();
        _interstitial = null;
        _preloadInterstitial();
        finish();
      },
    );

    _interstitial = null;
    _opensSinceLastInterstitial = 0;
    _lastInterstitialShown = now;
    try {
      await ad.show();
    } catch (error) {
      _logger.debug('Interstitial ad show threw', error);
      ad.dispose();
      _interstitial = null;
      _preloadInterstitial();
      finish();
    }
    // Never leave navigation hanging if the SDK omits a dismissal callback.
    await dismissed.future.timeout(
      const Duration(minutes: 2),
      onTimeout: () {},
    );
  }

  /// True when UMP requires an entry point for privacy choices. Shown in
  /// Settings so users can revisit consent.
  Future<bool> privacyOptionsRequired() async {
    if (!config.enabled || !config.isSupportedPlatform) return false;
    try {
      final status = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      return status == PrivacyOptionsRequirementStatus.required;
    } catch (error) {
      _logger.debug('Privacy options status unavailable', error);
      return false;
    }
  }

  /// Presents the UMP privacy options form when required. Returns true if a
  /// form was displayed.
  Future<bool> showPrivacyOptionsForm() async {
    if (!config.enabled || !config.isSupportedPlatform) return false;
    try {
      if (!await privacyOptionsRequired()) return false;
      await ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) {
          _logger.debug('Privacy options form error', error.message);
        }
      });
      if (!_sdkInitialized) {
        await _startSdkIfConsentAllows();
      }
      return true;
    } catch (error) {
      _logger.warn('Could not show privacy options form', error: error);
      return false;
    }
  }

  void dispose() {
    _disposed = true;
    _interstitialRetryTimer?.cancel();
    _interstitialRetryTimer = null;
    _sdkInitialized = false;
    ready.value = false;
    ready.dispose();
    _interstitial?.dispose();
    _interstitial = null;
  }
}
