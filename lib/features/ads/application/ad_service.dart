import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../domain/ad_config.dart';

/// Owns Google Mobile Ads initialization and UMP consent so inline native
/// sponsored cards never request ads ahead of user consent.
class AdService {
  AdService({AdConfig? config}) : config = config ?? AdConfig.fromEnvironment;

  final AdConfig config;

  /// Flips to true once UMP allows ad requests and the SDK is initialized.
  final ValueNotifier<bool> ready = ValueNotifier(false);

  Future<void>? _initFuture;
  bool _disposed = false;
  bool _sdkInitialized = false;

  bool get isReady => ready.value;
  String get nativeUnitId => config.nativeUnitId(defaultTargetPlatform);
  bool get nativeEnabled =>
      config.enabled && config.nativeEnabled && config.hasNativeUnitId;

  Future<void> initialize() {
    final existing = _initFuture;
    if (existing != null) return existing;
    final future = _initialize();
    _initFuture = future;
    return future;
  }

  Future<void> _initialize() async {
    if (!nativeEnabled || !config.isSupportedPlatform) return;
    try {
      await _requestConsent();
      await _startSdkIfConsentAllows();
    } catch (_) {
      // Ad SDK failures should never block app startup.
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
        if (!updated.isCompleted) updated.complete();
      },
    );
    await updated.future.timeout(const Duration(seconds: 8), onTimeout: () {});

    try {
      await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
    } catch (_) {
      // Consent form errors fall back to non-personalized behavior.
    }
  }

  Future<void> _startSdkIfConsentAllows() async {
    if (_sdkInitialized || _disposed) return;
    var canRequestAds = false;
    try {
      canRequestAds = await ConsentInformation.instance.canRequestAds();
    } catch (_) {
      // Platform consent status unavailable; canRequestAds stays false.
    }
    if (!canRequestAds || _disposed) return;
    await MobileAds.instance.initialize();
    if (_disposed) return;
    _sdkInitialized = true;
    ready.value = true;
  }

  /// True when UMP requires an entry point for privacy choices. Shown in
  /// Settings so users can revisit consent.
  Future<bool> privacyOptionsRequired() async {
    if (!nativeEnabled || !config.isSupportedPlatform) return false;
    try {
      final status = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      return status == PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  /// Presents the UMP privacy options form when required. Returns true if a
  /// form was displayed.
  Future<bool> showPrivacyOptionsForm() async {
    if (!nativeEnabled || !config.isSupportedPlatform) return false;
    try {
      if (!await privacyOptionsRequired()) return false;
      await ConsentForm.showPrivacyOptionsForm((_) {});
      if (!_sdkInitialized) {
        await _startSdkIfConsentAllows();
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  void dispose() {
    _disposed = true;
    _sdkInitialized = false;
    ready.value = false;
    ready.dispose();
  }
}
