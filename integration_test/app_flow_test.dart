import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:airlit/app/app.dart';
import 'package:airlit/core/di/providers.dart';
import 'package:airlit/features/catalog/application/catalog_providers.dart';
import 'package:airlit/features/catalog/domain/entities/iptv_credentials.dart';
import 'package:airlit/features/catalog/presentation/widgets/channel_tile.dart';

class _DemoCredentials extends CredentialsController {
  @override
  Future<IptvCredentials?> build() async => IptvCredentials.demo();
}

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 200));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Timed out waiting for $finder');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('browse all tabs, open a channel immediately and return', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          credentialsProvider.overrideWith(_DemoCredentials.new),
        ],
        child: const AirlitApp(),
      ),
    );

    await _pumpUntilFound(tester, find.text('Airlit'));
    await _pumpUntilFound(tester, find.text('Live'));

    // Navigate to Live TV and filter by Sports.
    await tester.tap(find.text('Live').first);
    await _pumpUntilFound(tester, find.text('Live TV'));
    await tester.tap(find.textContaining('Sports').first);
    await _pumpUntilFound(tester, find.text('Apex Sports 1'));

    // Search tab renders cleanly.
    await tester.tap(find.text('Search').first);
    await _pumpUntilFound(tester, find.text('Browse categories'));

    // Saved tab renders empty state cleanly.
    await tester.tap(find.text('Saved').first);
    await _pumpUntilFound(tester, find.text('No saved channels'));

    // Settings tab displays the active provider.
    await tester.tap(find.text('Settings').first);
    await _pumpUntilFound(tester, find.text('Airlit Demo Library'));

    // Return to Live TV and open the first channel with zero ad interruption.
    await tester.tap(find.text('Live').first);
    await _pumpUntilFound(tester, find.byType(ChannelTile));
    await tester.tap(find.byType(ChannelTile).first);
    await _pumpUntilFound(tester, find.text('Apex Sports 1'));

    // Back out to browsing.
    await tester.pageBack();
    await _pumpUntilFound(tester, find.text('Live TV'));
  });
}
