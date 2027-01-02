import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:airlit/core/di/providers.dart';
import 'package:airlit/core/utils/device_profile.dart';
import 'package:airlit/features/ads/application/ad_providers.dart';
import 'package:airlit/features/ads/application/ad_service.dart';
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

  testWidgets('stays fully collapsed (including padding) when unit ID is empty', (
    tester,
  ) async {
    const emptyConfig = AdConfig(enabled: true, nativeEnabled: true, androidNativeId: '');
    final service = AdService(config: emptyConfig)..ready.value = true;
    addTearDown(service.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceProfileProvider.overrideWithValue(
            const DeviceProfile(platform: 'android'),
          ),
          adConfigProvider.overrideWithValue(emptyConfig),
          adServiceProvider.overrideWithValue(service),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: InlineNativeAd(
              placement: 'test',
              padding: EdgeInsets.all(24),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.getSize(find.byType(InlineNativeAd)), Size.zero);
    expect(find.text('Sponsored · Ad'), findsNothing);
  });

  testWidgets('stays fully collapsed (including padding) while ad has not loaded', (
    tester,
  ) async {
    const config = AdConfig(
      enabled: true,
      nativeEnabled: true,
      androidNativeId: 'ca-app-pub-1234567890123456/1234567890',
    );
    final service = AdService(config: config)..ready.value = true;
    addTearDown(service.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceProfileProvider.overrideWithValue(
            const DeviceProfile(platform: 'android'),
          ),
          adConfigProvider.overrideWithValue(config),
          adServiceProvider.overrideWithValue(service),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: InlineNativeAd(
              placement: 'test',
              padding: EdgeInsets.all(24),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.getSize(find.byType(InlineNativeAd)), Size.zero);
    expect(find.text('Sponsored · Ad'), findsNothing);
    // Flush the 15s load timeout timer before test teardown.
    await tester.pump(const Duration(seconds: 16));
    expect(tester.getSize(find.byType(InlineNativeAd)), Size.zero);
  });
}
