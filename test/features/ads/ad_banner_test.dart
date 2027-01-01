import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:airlit/core/di/providers.dart';
import 'package:airlit/core/utils/device_profile.dart';
import 'package:airlit/features/ads/application/ad_providers.dart';
import 'package:airlit/features/ads/domain/ad_config.dart';
import 'package:airlit/features/ads/presentation/ad_banner.dart';

void main() {
  Future<ProviderContainer> pumpBanner(
    WidgetTester tester,
    DeviceProfile profile, {
    AdConfig config = const AdConfig(),
    String placement = 'home',
  }) async {
    final container = ProviderContainer(
      overrides: [
        deviceProfileProvider.overrideWithValue(profile),
        adConfigProvider.overrideWithValue(config),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(body: AdBanner(placement: placement)),
        ),
      ),
    );
    await tester.pump();
    return container;
  }

  testWidgets('stays collapsed on non-mobile profiles', (tester) async {
    await pumpBanner(tester, const DeviceProfile(platform: 'linux'));
    expect(find.byType(AdBanner), findsOneWidget);
    expect(tester.getSize(find.byType(AdBanner)), Size.zero);
  });

  testWidgets('stays collapsed on Android TV', (tester) async {
    await pumpBanner(
      tester,
      const DeviceProfile(platform: 'android', isTelevision: true),
    );
    expect(tester.getSize(find.byType(AdBanner)), Size.zero);
  });

  testWidgets('stays collapsed when banners are disabled', (tester) async {
    await pumpBanner(
      tester,
      const DeviceProfile(platform: 'android'),
      config: const AdConfig(bannerEnabled: false),
    );
    expect(tester.getSize(find.byType(AdBanner)), Size.zero);
  });

  testWidgets('waits for consent readiness on phones before requesting', (
    tester,
  ) async {
    await pumpBanner(tester, const DeviceProfile(platform: 'android'));
    expect(tester.getSize(find.byType(AdBanner)), Size.zero);
  });

  testWidgets('tracks session dismissals cleanly and restores them', (
    tester,
  ) async {
    final container = await pumpBanner(
      tester,
      const DeviceProfile(platform: 'android'),
      placement: 'home',
    );
    final notifier = container.read(dismissedBannerPlacementsProvider.notifier);
    notifier.dismiss('home');
    await tester.pump();
    expect(container.read(dismissedBannerPlacementsProvider), {'home'});
    expect(tester.getSize(find.byType(AdBanner)), Size.zero);

    notifier.restoreAll();
    await tester.pump();
    expect(container.read(dismissedBannerPlacementsProvider), isEmpty);
  });
}
