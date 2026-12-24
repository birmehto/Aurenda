import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aurenda/core/di/providers.dart';
import 'package:aurenda/features/catalog/application/catalog_providers.dart';
import 'package:aurenda/core/storage/secure_credential_store.dart';
import 'package:aurenda/features/catalog/domain/entities/iptv_credentials.dart';

class _MemoryStore extends SecureCredentialStore {
  IptvCredentials? value;
  bool failReadsAfterSave = false;
  int readCount = 0;

  @override
  Future<IptvCredentials?> read() async {
    readCount++;
    if (failReadsAfterSave) return null;
    return value;
  }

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

  test(
    'connecting a provider rebuilds the catalogue without a cycle',
    () async {
      container.listen(catalogProvider, (_, _) {}, fireImmediately: true);
      await container.read(credentialsProvider.future);
      await expectLater(
        container.read(catalogProvider.future),
        throwsStateError,
      );

      await container
          .read(credentialsProvider.notifier)
          .connect(IptvCredentials.demo());

      expect(store.value, isNotNull);
      final catalog = await container.read(catalogProvider.future);
      expect(catalog.channels, isNotEmpty);
    },
  );

  test(
    'keeps freshly connected credentials in memory when storage read lags',
    () async {
      store.failReadsAfterSave = true;
      container.listen(catalogProvider, (_, _) {}, fireImmediately: true);
      await container.read(credentialsProvider.future);
      final readsBeforeConnect = store.readCount;

      await container
          .read(credentialsProvider.notifier)
          .connect(IptvCredentials.demo());

      expect(container.read(credentialsProvider).value, IptvCredentials.demo());
      expect(store.readCount, readsBeforeConnect);
      final catalog = await container.read(catalogProvider.future);
      expect(catalog.channels, isNotEmpty);
    },
  );

  test(
    'reconnecting with equal credentials invalidates the catalogue',
    () async {
      container.listen(catalogProvider, (_, _) {}, fireImmediately: true);
      await container.read(credentialsProvider.future);
      final credentials = container.read(credentialsProvider.notifier);
      await credentials.connect(IptvCredentials.demo());
      final first = await container.read(catalogProvider.future);

      var updates = 0;
      final sub = container.listen(catalogProvider, (_, _) => updates++);
      addTearDown(sub.close);
      await credentials.connect(IptvCredentials.demo());
      final second = await container.read(catalogProvider.future);

      expect(updates, greaterThan(0));
      expect(identical(first, second), isFalse);
    },
  );

  test('disconnecting makes the catalogue unavailable again', () async {
    container.listen(catalogProvider, (_, _) {}, fireImmediately: true);
    await container.read(credentialsProvider.future);
    await container
        .read(credentialsProvider.notifier)
        .connect(IptvCredentials.demo());
    await container.read(catalogProvider.future);

    await container.read(credentialsProvider.notifier).disconnect();

    expect(store.value, isNull);
    expect(await container.read(credentialsProvider.future), isNull);
    await expectLater(container.read(catalogProvider.future), throwsStateError);
  });
}
