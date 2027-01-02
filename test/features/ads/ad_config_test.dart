import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:airlit/features/ads/domain/ad_config.dart';

void main() {
  group('AdConfig', () {
    const config = AdConfig(
      enabled: true,
      bannerEnabled: true,
      nativeEnabled: true,
      interstitialsEnabled: true,
      androidBannerId: 'android-banner',
      androidNativeId: 'android-native',
      androidInterstitialId: 'android-interstitial',
      iosBannerId: 'ios-banner',
      iosNativeId: 'ios-native',
      iosInterstitialId: 'ios-interstitial',
    );

    test('defaults to strictly non-interruptive ad placements', () {
      const defaults = AdConfig();
      expect(defaults.enabled, isTrue);
      expect(defaults.bannerEnabled, isFalse);
      expect(defaults.nativeEnabled, isTrue);
      expect(defaults.interstitialsEnabled, isFalse);
    });

    test('uses configured IDs per platform', () {
      expect(config.bannerUnitId(TargetPlatform.android), 'android-banner');
      expect(config.nativeUnitId(TargetPlatform.android), 'android-native');
      expect(
        config.interstitialUnitId(TargetPlatform.android),
        'android-interstitial',
      );
      expect(config.bannerUnitId(TargetPlatform.iOS), 'ios-banner');
      expect(config.nativeUnitId(TargetPlatform.iOS), 'ios-native');
      expect(config.interstitialUnitId(TargetPlatform.iOS), 'ios-interstitial');
      expect(config.usesTestUnits(TargetPlatform.android), isFalse);
    });

    test('falls back to Google test units when no ID is supplied', () {
      const empty = AdConfig();
      expect(
        empty.bannerUnitId(TargetPlatform.android),
        AdTestIds.androidBanner,
      );
      expect(
        empty.nativeUnitId(TargetPlatform.android),
        AdTestIds.androidNative,
      );
      expect(
        empty.interstitialUnitId(TargetPlatform.android),
        AdTestIds.androidInterstitial,
      );
      expect(empty.usesTestUnits(TargetPlatform.android), isTrue);
    });

    test('ignores whitespace-only overrides', () {
      const spaced = AdConfig(androidBannerId: '   ', androidNativeId: '\t');
      expect(
        spaced.bannerUnitId(TargetPlatform.android),
        AdTestIds.androidBanner,
      );
      expect(
        spaced.nativeUnitId(TargetPlatform.android),
        AdTestIds.androidNative,
      );
      expect(spaced.usesTestUnits(TargetPlatform.android), isTrue);
    });

    test('ignores empty interstitial ID when interstitials are disabled', () {
      const nonInterruptive = AdConfig(
        androidBannerId: 'live-banner',
        androidNativeId: 'live-native',
        interstitialsEnabled: false,
      );
      expect(nonInterruptive.usesTestUnits(TargetPlatform.android), isFalse);
    });
  });

  group('AdImpressionPolicy', () {
    const policy = AdImpressionPolicy(
      opensPerInterstitial: 3,
      minimumInterval: Duration(minutes: 3),
    );
    final now = DateTime(2026, 12, 24, 12);

    test('waits for the first opens threshold', () {
      expect(
        policy.shouldShowInterstitial(
          opensSinceLastInterstitial: 2,
          lastShownAt: null,
          now: now,
        ),
        isFalse,
      );
      expect(
        policy.shouldShowInterstitial(
          opensSinceLastInterstitial: 3,
          lastShownAt: null,
          now: now,
        ),
        isTrue,
      );
    });

    test('enforces the minimum time between interstitials', () {
      expect(
        policy.shouldShowInterstitial(
          opensSinceLastInterstitial: 3,
          lastShownAt: now.subtract(const Duration(minutes: 2)),
          now: now,
        ),
        isFalse,
      );
      expect(
        policy.shouldShowInterstitial(
          opensSinceLastInterstitial: 3,
          lastShownAt: now.subtract(const Duration(minutes: 3)),
          now: now,
        ),
        isTrue,
      );
    });
  });
}
