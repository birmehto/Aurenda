import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:aurenda/app/app.dart';
import 'package:aurenda/core/di/providers.dart';
import 'package:aurenda/features/catalog/application/catalog_providers.dart';
import 'package:aurenda/features/catalog/domain/entities/iptv_credentials.dart';
import 'package:aurenda/features/catalog/presentation/widgets/channel_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DemoCredentials extends CredentialsController {
  @override
  Future<IptvCredentials?> build() async => IptvCredentials.demo();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('browse live TV, open a channel and return', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          credentialsProvider.overrideWith(_DemoCredentials.new),
        ],
        child: const AurendaApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));

    expect(
      find.text('Aurenda Demo Library').evaluate().isNotEmpty ||
          find.text('Aurora News 24').evaluate().isNotEmpty,
      isTrue,
    );

    // Navigate to Live TV.
    await tester.tap(find.text('Live').first);
    await tester.pumpAndSettle();
    expect(find.text('Live TV'), findsOneWidget);

    // Filter by the Sports category.
    await tester.tap(find.textContaining('Sports').first);
    await tester.pumpAndSettle();
    expect(find.text('Apex Sports 1'), findsOneWidget);

    // Open the first channel.
    await tester.tap(find.byType(ChannelTile).first);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Apex Sports 1'), findsWidgets);

    // Back out to browsing.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Live TV'), findsOneWidget);
  });
}
