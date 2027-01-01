import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:airlit/core/di/providers.dart';
import 'package:airlit/core/utils/device_profile.dart';
import 'package:airlit/features/ads/application/ad_providers.dart';
import 'package:airlit/features/ads/domain/ad_config.dart';
import 'package:airlit/features/ads/presentation/inline_native_ad.dart';

void main() {
  Future<void> pumpNativeAd(
    WidgetTester tester,
    DeviceProfile profile, {
    AdConfig config = const AdConfig(),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceProfileProvider.overrideWithValue(profile),
          adConfigProvider.overrideWithValue(config),
        ],
        child: const MaterialApp(
          home: Scaffold(body: InlineNativeAd(placement: 'test')),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('stays collapsed on desktop profiles', (tester) async {
    await pumpNativeAd(tester, const DeviceProfile(platform: 'linux'));
    expect(find.byType(InlineNativeAd), findsOneWidget);
    expect(tester.getSize(find.byType(InlineNativeAd)), Size.zero);
  });

  testWidgets('stays collapsed on Android TV', (tester) async {
    await pumpNativeAd(
      tester,
      const DeviceProfile(platform: 'android', isTelevision: true),
    );
    expect(tester.getSize(find.byType(InlineNativeAd)), Size.zero);
  });

  testWidgets('stays collapsed when native ads are disabled', (tester) async {
    await pumpNativeAd(
      tester,
      const DeviceProfile(platform: 'android'),
      config: const AdConfig(nativeEnabled: false),
    );
    expect(tester.getSize(find.byType(InlineNativeAd)), Size.zero);
  });

  testWidgets('waits for consent readiness on phones before requesting', (
    tester,
  ) async {
    await pumpNativeAd(tester, const DeviceProfile(platform: 'android'));
    expect(tester.getSize(find.byType(InlineNativeAd)), Size.zero);
  });
}
