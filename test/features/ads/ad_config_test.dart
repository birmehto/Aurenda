import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aurenda/features/ads/domain/ad_config.dart';

void main() {
  group('AdConfig', () {
    const config = AdConfig(
      enabled: true,
      androidBannerId: 'android-banner',
      androidInterstitialId: 'android-interstitial',
      iosBannerId: 'ios-banner',
      iosInterstitialId: 'ios-interstitial',
    );

    test('uses configured IDs per platform', () {
      expect(config.bannerUnitId(TargetPlatform.android), 'android-banner');
      expect(
        config.interstitialUnitId(TargetPlatform.android),
        'android-interstitial',
      );
      expect(config.bannerUnitId(TargetPlatform.iOS), 'ios-banner');
      expect(config.interstitialUnitId(TargetPlatform.iOS), 'ios-interstitial');
      expect(config.usesTestUnits(TargetPlatform.android), isFalse);
    });

    test('falls back to Google test units when no ID is supplied', () {
      const empty = AdConfig();
      final banner = empty.bannerUnitId(TargetPlatform.android);
      final interstitial = empty.interstitialUnitId(TargetPlatform.android);
      expect(banner, AdTestIds.androidBanner);
      expect(interstitial, AdTestIds.androidInterstitial);
      expect(empty.usesTestUnits(TargetPlatform.android), isTrue);
    });

    test('ignores whitespace-only overrides', () {
      const spaced = AdConfig(androidBannerId: '   ');
      expect(
        spaced.bannerUnitId(TargetPlatform.android),
        AdTestIds.androidBanner,
      );
      expect(spaced.usesTestUnits(TargetPlatform.android), isTrue);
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
