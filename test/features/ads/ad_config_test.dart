import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:airlit/features/ads/domain/ad_config.dart';

void main() {
  group('AdConfig', () {
    const config = AdConfig(
      enabled: true,
      nativeEnabled: true,
      androidNativeId: 'ca-app-pub-1234567890123456/9876543210',
    );

    test('defaults to non-interruptive native ads', () {
      const defaults = AdConfig();
      expect(defaults.enabled, isTrue);
      expect(defaults.nativeEnabled, isTrue);
    });

    test('uses configured Android native unit ID directly', () {
      expect(
        config.nativeUnitId(TargetPlatform.android),
        'ca-app-pub-1234567890123456/9876543210',
      );
      expect(config.hasNativeUnitId, isTrue);
    });

    test('does not fall back to a sample test ID when empty', () {
      const empty = AdConfig();
      expect(empty.nativeUnitId(TargetPlatform.android), isEmpty);
      expect(empty.hasNativeUnitId, isFalse);
    });

    test('ignores whitespace-only overrides', () {
      const spaced = AdConfig(androidNativeId: '   \t');
      expect(spaced.nativeUnitId(TargetPlatform.android), isEmpty);
      expect(spaced.hasNativeUnitId, isFalse);
    });
  });
}
