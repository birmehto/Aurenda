import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aurenda/core/di/providers.dart';
import 'package:aurenda/core/storage/secure_credential_store.dart';
import 'package:aurenda/features/catalog/domain/entities/iptv_credentials.dart';

class _MemoryStore extends SecureCredentialStore {
  IptvCredentials? value;

  @override
  Future<IptvCredentials?> read() async => value;

  @override
  Future<void> save(IptvCredentials credentials) async {
    value = credentials;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;
  late _MemoryStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    store = _MemoryStore();
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        secureStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);
  });

  test('connecting a provider rebuilds the catalogue without a cycle', () async {
    container.listen(catalogProvider, (_, _) {}, fireImmediately: true);
    await container.read(credentialsProvider.future);
    await expectLater(container.read(catalogProvider.future), throwsStateError);

    await container
        .read(credentialsProvider.notifier)
        .connect(IptvCredentials.demo());

    expect(store.value, isNotNull);
    final catalog = await container.read(catalogProvider.future);
    expect(catalog.channels, isNotEmpty);
  });
}
