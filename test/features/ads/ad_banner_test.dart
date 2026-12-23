import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:aurenda/core/di/providers.dart';
import 'package:aurenda/core/utils/device_profile.dart';
import 'package:aurenda/features/ads/presentation/ad_banner.dart';

void main() {
  Future<void> pumpBanner(WidgetTester tester, DeviceProfile profile) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [deviceProfileProvider.overrideWithValue(profile)],
        child: const MaterialApp(home: Scaffold(body: AdBanner())),
      ),
    );
    await tester.pump();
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

  testWidgets('waits for consent readiness on phones before requesting', (
    tester,
  ) async {
    await pumpBanner(tester, const DeviceProfile(platform: 'android'));
    // The service has not completed consent + SDK init, so no ad widget exists.
    expect(tester.getSize(find.byType(AdBanner)), Size.zero);
  });
}
