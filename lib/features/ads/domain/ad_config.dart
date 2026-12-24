import 'package:flutter/foundation.dart';

import '../../../core/config/app_env.dart';

/// Google's sample AdMob IDs. They always return test ads and are safe to
/// ship in debug builds, emulator runs and widget tests.
abstract final class AdTestIds {
  static const String androidAppId = 'ca-app-pub-3940256099942544~3347511713';
  static const String androidBanner = 'ca-app-pub-3940256099942544/9214589741';
  static const String androidInterstitial =
      'ca-app-pub-3940256099942544/1033173712';

  static const String iosAppId = 'ca-app-pub-3940256099942544~1458002511';
  static const String iosBanner = 'ca-app-pub-3940256099942544/2934735716';
  static const String iosInterstitial =
      'ca-app-pub-3940256099942544/4411468910';
}

/// Resolves the AdMob unit IDs for the current platform from build-time
/// configuration, falling back to Google's test units.
@immutable
class AdConfig {
  const AdConfig({
    this.enabled = AppEnv.adsEnabled,
    this.androidBannerId = AppEnv.admobAndroidBannerId,
    this.androidInterstitialId = AppEnv.admobAndroidInterstitialId,
    this.iosBannerId = AppEnv.admobIosBannerId,
    this.iosInterstitialId = AppEnv.admobIosInterstitialId,
  });

  static const AdConfig fromEnvironment = AdConfig();

  final bool enabled;
  final String androidBannerId;
  final String androidInterstitialId;
  final String iosBannerId;
  final String iosInterstitialId;

  bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  String bannerUnitId(TargetPlatform platform) {
    final override = platform == TargetPlatform.iOS
        ? iosBannerId
        : androidBannerId;
    if (override.trim().isNotEmpty) return override.trim();
    return platform == TargetPlatform.iOS
        ? AdTestIds.iosBanner
        : AdTestIds.androidBanner;
  }

  String interstitialUnitId(TargetPlatform platform) {
    final override = platform == TargetPlatform.iOS
        ? iosInterstitialId
        : androidInterstitialId;
    if (override.trim().isNotEmpty) return override.trim();
    return platform == TargetPlatform.iOS
        ? AdTestIds.iosInterstitial
        : AdTestIds.androidInterstitial;
  }

  bool usesTestUnits(TargetPlatform platform) {
    final banner = platform == TargetPlatform.iOS
        ? iosBannerId
        : androidBannerId;
    final interstitial = platform == TargetPlatform.iOS
        ? iosInterstitialId
        : androidInterstitialId;
    return banner.trim().isEmpty || interstitial.trim().isEmpty;
  }
}

/// Decides when a full-screen interstitial is due. Keeping this pure makes the
/// frequency cap predictable and easy to test.
@immutable
class AdImpressionPolicy {
  const AdImpressionPolicy({
    this.opensPerInterstitial = 3,
    this.minimumInterval = const Duration(minutes: 3),
  });

  /// Channel opens required before an interstitial is eligible. The first
  /// sessions stay ad-free so the app never feels hostile on first launch.
  final int opensPerInterstitial;

  /// Minimum time between two interstitials.
  final Duration minimumInterval;

  bool shouldShowInterstitial({
    required int opensSinceLastInterstitial,
    required DateTime? lastShownAt,
    required DateTime now,
  }) {
    if (opensSinceLastInterstitial < opensPerInterstitial) return false;
    if (lastShownAt == null) return true;
    return now.difference(lastShownAt) >= minimumInterval;
  }
}
