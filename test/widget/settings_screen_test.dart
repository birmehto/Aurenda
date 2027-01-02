import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';

import 'package:airlit/core/config/app_env.dart';
import 'package:airlit/core/di/providers.dart';
import 'package:airlit/core/storage/secure_credential_store.dart';
import 'package:airlit/core/theme/app_palette.dart';
import 'package:airlit/core/theme/app_theme.dart';
import 'package:airlit/core/utils/device_profile.dart';
import 'package:airlit/features/ads/application/ad_providers.dart';
import 'package:airlit/features/catalog/application/catalog_providers.dart';
import 'package:airlit/features/catalog/domain/entities/catalog.dart';
import 'package:airlit/features/catalog/domain/entities/channel.dart';
import 'package:airlit/features/catalog/domain/entities/iptv_credentials.dart';
import 'package:airlit/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:airlit/features/player/domain/playback_request.dart';
import 'package:airlit/features/settings/application/settings_controller.dart';
import 'package:airlit/features/settings/domain/app_settings.dart';
import 'package:airlit/features/settings/presentation/settings_screen.dart';

class _MemoryStore extends SecureCredentialStore {
  _MemoryStore(this.value);

  IptvCredentials? value;

  @override
  Future<IptvCredentials?> read() async => value;

  @override
  Future<void> save(IptvCredentials credentials) async => value = credentials;

  @override
  Future<void> clear() async => value = null;
}

class _StaticCredentials extends CredentialsController {
  _StaticCredentials(this.credentials);

  final IptvCredentials credentials;

  @override
  Future<IptvCredentials?> build() async => credentials;
}

class _FakeRepository implements CatalogRepository {
  _FakeRepository(this.credentials, this.catalog);

  @override
  final IptvCredentials credentials;

  final Catalog catalog;

  @override
  Future<ProviderSession> authenticate() async => catalog.session;

  @override
  Future<Catalog> load({bool forceRefresh = false}) async => catalog;

  @override
  Future<PlaybackSource> playbackSource(Channel channel) async =>
      PlaybackSource(candidates: ['https://example.com/${channel.id}.m3u8']);
}

Catalog _catalog({required bool demo}) {
  final session = demo
      ? const ProviderSession(
          providerName: 'Airlit Demo Library',
          kind: ProviderKind.demo,
          isDemo: true,
        )
      : ProviderSession(
          providerName: 'Nova Streams TV',
          kind: ProviderKind.xtream,
          isDemo: false,
          status: 'Active',
          expiresAt: DateTime(2027, 6, 18),
          maxConnections: 5,
          activeConnections: 2,
        );
  return Catalog(
    categories: const [],
    channels: const [],
    byCategory: const {},
    session: session,
  );
}

void main() {
  const demo = IptvCredentials(kind: ProviderKind.demo);
  const xtream = IptvCredentials(
    kind: ProviderKind.xtream,
    serverUrl: 'https://nova.streams.tv:8080',
    username: 'alex_streams',
    password: 'secret',
  );

  Future<ProviderContainer> pumpSettings(
    WidgetTester tester, {
    required Size size,
    required IptvCredentials credentials,
    required Catalog catalog,
    DeviceProfile profile = const DeviceProfile(platform: 'android'),
    bool ads = false,
    bool privacyOptionsRequired = false,
    double textScale = 1.0,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        secureStoreProvider.overrideWithValue(_MemoryStore(credentials)),
        deviceProfileProvider.overrideWithValue(profile),
        packageInfoProvider.overrideWith(
          (ref) async => PackageInfo(
            appName: 'Airlit',
            packageName: 'com.bir.airlit',
            version: '1.4.0',
            buildNumber: '42',
          ),
        ),
        credentialsProvider.overrideWith(() => _StaticCredentials(credentials)),
        catalogRepositoryProvider.overrideWithValue(
          _FakeRepository(credentials, catalog),
        ),
        adsSupportedProvider.overrideWithValue(ads),
        privacyOptionsRequiredProvider.overrideWith(
          (ref) async => privacyOptionsRequired,
        ),
      ],
    );
    addTearDown(container.dispose);

    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 600));
    return container;
  }

  testWidgets('renders the provider panel, sections and action affordances', (
    tester,
  ) async {
    await pumpSettings(
      tester,
      size: const Size(1280, 800),
      credentials: demo,
      catalog: _catalog(demo: true),
      profile: const DeviceProfile(platform: 'linux'),
    );

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Airlit Demo Library'), findsOneWidget);
    expect(find.text('Refresh library'), findsOneWidget);
    expect(find.text('Change connection'), findsOneWidget);
    expect(find.text('Playback'), findsOneWidget);
    expect(find.text('Experience'), findsNothing);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Theme mode'), findsOneWidget);
    expect(find.text('Accent color'), findsOneWidget);
    expect(find.text('Channel view'), findsOneWidget);
    expect(find.text('Data'), findsOneWidget);
    expect(find.text('Support'), findsNothing);
    expect(find.text('About'), findsOneWidget);
    expect(find.text('Grid density'), findsOneWidget);

    // Only tappable rows receive a chevron: four Data actions, open-source
    // licences, and the privacy link when configured.
    final expectedChevrons = AppEnv.privacyPolicyUrl.trim().isNotEmpty ? 6 : 5;
    expect(
      find.byIcon(Icons.chevron_right_rounded),
      findsNWidgets(expectedChevrons),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('toggles, swatches and density chips update settings', (
    tester,
  ) async {
    final container = await pumpSettings(
      tester,
      size: const Size(360, 800),
      credentials: demo,
      catalog: _catalog(demo: true),
    );
    expect(container.read(settingsProvider).preferHls, isTrue);

    await tester.tap(find.text('Prefer HLS streams'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(container.read(settingsProvider).preferHls, isFalse);

    await tester.ensureVisible(find.text('Light'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Light'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(container.read(settingsProvider).themeMode, AppThemeMode.light);

    await tester.ensureVisible(find.byTooltip('Emerald'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byTooltip('Emerald'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(container.read(settingsProvider).palette, AppPalette.emerald);

    await tester.ensureVisible(find.text('Grid'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Grid'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(container.read(settingsProvider).liveViewMode, LiveViewMode.grid);

    await tester.ensureVisible(find.text('Compact'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Compact'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(container.read(settingsProvider).gridDensity, GridDensity.compact);

    await tester.ensureVisible(find.text('Clear watch history'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Clear watch history'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Watch history cleared'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows account metadata and confirms disconnect for a provider', (
    tester,
  ) async {
    await pumpSettings(
      tester,
      size: const Size(1280, 800),
      credentials: xtream,
      catalog: _catalog(demo: false),
      profile: const DeviceProfile(platform: 'linux'),
    );

    expect(find.text('Nova Streams TV'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('ACCOUNT'), findsOneWidget);
    expect(find.text('EXPIRES'), findsOneWidget);
    expect(find.text('CONNECTIONS'), findsOneWidget);
    expect(find.text('2 of 5'), findsOneWidget);
    expect(find.text('Disconnect'), findsOneWidget);

    await tester.tap(find.text('Disconnect'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Disconnect provider?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Disconnect provider?'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits narrow screens with enlarged text', (tester) async {
    await pumpSettings(
      tester,
      size: const Size(320, 640),
      credentials: xtream,
      catalog: _catalog(demo: false),
      textScale: 1.2,
      ads: true,
    );

    expect(find.text('Nova Streams TV'), findsOneWidget);
    expect(find.text('Non-interruptive ads'), findsNothing);
    expect(find.text('Ad privacy choices'), findsNothing);
    await tester.ensureVisible(find.text('Privacy'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows Ad privacy choices under About only when UMP requires it', (
    tester,
  ) async {
    await pumpSettings(
      tester,
      size: const Size(1280, 900),
      credentials: demo,
      catalog: _catalog(demo: true),
      ads: true,
      privacyOptionsRequired: true,
    );

    expect(find.text('About'), findsOneWidget);
    expect(find.text('Ad privacy choices'), findsOneWidget);
    expect(find.text('Ads'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('scrolls vertically when dragging on a settings toggle', (
    tester,
  ) async {
    await pumpSettings(
      tester,
      size: const Size(390, 800),
      credentials: demo,
      catalog: _catalog(demo: true),
    );

    final before = tester.getTopLeft(find.text('Prefer HLS streams')).dy;
    await tester.drag(find.text('Prefer HLS streams'), const Offset(0, -400));
    await tester.pumpAndSettle();
    final after = tester.getTopLeft(find.text('Prefer HLS streams')).dy;

    expect(after, lessThan(before));
    expect(tester.takeException(), isNull);
  });
}
