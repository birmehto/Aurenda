import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/di/providers.dart';
import '../../favorites/favorites_controller.dart';
import '../../history/history_controller.dart';
import '../data/catalog_builder.dart';
import '../data/catalog_cache.dart';
import '../data/repositories/demo_catalog_repository.dart';
import '../data/repositories/remote_catalog_repository.dart';
import '../data/sources/demo_source.dart';
import '../data/sources/iptv_source.dart';
import '../data/sources/m3u_source.dart';
import '../data/sources/xtream_source.dart';
import '../domain/entities/catalog.dart';
import '../domain/entities/category.dart';
import '../domain/entities/channel.dart';
import '../domain/entities/iptv_credentials.dart';
import '../domain/repositories/catalog_repository.dart';

final catalogCacheProvider = Provider<CatalogCache>((ref) => CatalogCache());

/// Resolves stored or build-time credentials on startup.
final credentialsProvider =
    AsyncNotifierProvider<CredentialsController, IptvCredentials?>(
      CredentialsController.new,
      retry: (retryCount, error) => null,
    );

/// Incremented whenever the active provider changes so the catalogue reloads
/// even when reconnecting with credentials equal to the current ones.
final providerRevisionProvider =
    NotifierProvider<ProviderRevisionController, int>(
      ProviderRevisionController.new,
    );

class ProviderRevisionController extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

class CredentialsController extends AsyncNotifier<IptvCredentials?> {
  @override
  Future<IptvCredentials?> build() async {
    if (AppEnv.forceDemo) return IptvCredentials.demo();
    final stored = await ref.watch(secureStoreProvider).read();
    if (stored != null) {
      return stored;
    }
    final publicUrl = ref.read(appPreferencesProvider).readPublicProviderUrl();
    if (publicUrl != null && publicUrl.trim().isNotEmpty) {
      final restored = IptvCredentials(
        kind: ProviderKind.m3u,
        m3uUrl: publicUrl.trim(),
      );
      return restored;
    }
    if (AppEnv.hasXtreamCredentials) {
      return IptvCredentials(
        kind: ProviderKind.xtream,
        serverUrl: AppEnv.baseUrl,
        username: AppEnv.username,
        password: AppEnv.password,
      );
    }
    if (AppEnv.hasM3uPlaylist) {
      return IptvCredentials(kind: ProviderKind.m3u, m3uUrl: AppEnv.m3uUrl);
    }
    return null;
  }

  Future<void> connect(IptvCredentials credentials) async {
    final store = ref.read(secureStoreProvider);
    final prefs = ref.read(appPreferencesProvider);
    final cache = ref.read(catalogCacheProvider);
    try {
      await store.save(credentials);
    } catch (_) {
      // Keystore unavailable on some desktop/emulator setups; keep in memory.
    }
    // Never store Xtream passwords in SharedPreferences; persist only
    // non-secret M3U playlist URLs so relaunches go straight to Home.
    if (credentials.kind == ProviderKind.m3u &&
        credentials.m3uUrl.trim().isNotEmpty) {
      await prefs.writePublicProviderUrl(credentials.m3uUrl.trim());
    } else {
      await prefs.clearPublicProviderUrl();
    }
    await cache.clear();
    if (!ref.mounted) return;
    // Keep the verified credentials in memory instead of re-reading storage:
    // a keystore read can lag or fail right after a write, which used to drop
    // the freshly connected provider. The catalogue is invalidated explicitly
    // so reconnecting with equal credentials still reloads it.
    state = AsyncData(credentials);
    ref.read(providerRevisionProvider.notifier).bump();
    ref.invalidate(favoritesProvider);
    ref.invalidate(historyProvider);
  }

  Future<void> useDemo() => connect(IptvCredentials.demo());

  Future<void> disconnect() async {
    final store = ref.read(secureStoreProvider);
    final prefs = ref.read(appPreferencesProvider);
    final cache = ref.read(catalogCacheProvider);
    try {
      await store.clear();
    } catch (_) {
      // Ignore keystore clear failures so disconnect still resets session state.
    }
    await prefs.clearPublicProviderUrl();
    await cache.clear();
    if (!ref.mounted) return;
    state = const AsyncData(null);
    ref.read(providerRevisionProvider.notifier).bump();
    ref.invalidate(favoritesProvider);
    ref.invalidate(historyProvider);
  }
}

/// Builds a repository for a set of credentials. Injected so the connect
/// flow can authenticate transient credentials without constructing data-layer
/// types directly.
final catalogRepositoryFactoryProvider =
    Provider<CatalogRepository Function(IptvCredentials)>((ref) {
      final cache = ref.watch(catalogCacheProvider);
      return (credentials) {
        if (credentials.isDemo) return DemoCatalogRepository();
        final IptvSource source = switch (credentials.kind) {
          ProviderKind.xtream => XtreamSource(credentials: credentials),
          ProviderKind.m3u => M3uSource(credentials: credentials),
          ProviderKind.demo => DemoSource(),
        };
        return RemoteCatalogRepository(source: source, cache: cache);
      };
    });

/// Repository for the active provider. Null while unauthenticated.
final catalogRepositoryProvider = Provider<CatalogRepository?>((ref) {
  final credentials = ref.watch(
    credentialsProvider.select((state) => state.value),
  );
  if (credentials == null) return null;
  return ref.watch(catalogRepositoryFactoryProvider)(credentials);
});

final catalogProvider = AsyncNotifierProvider<CatalogController, Catalog>(
  CatalogController.new,
  retry: (retryCount, error) => null,
);

class CatalogController extends AsyncNotifier<Catalog> {
  @override
  Future<Catalog> build() async {
    ref.watch(providerRevisionProvider);
    final credentials = await ref.watch(credentialsProvider.future);
    if (credentials == null) {
      throw StateError('No IPTV provider is configured.');
    }
    final repository = ref.watch(catalogRepositoryProvider);
    if (repository == null) {
      throw StateError('No IPTV provider is configured.');
    }
    return repository.load();
  }

  /// Reloads the provider. The in-flight flag lives in
  /// [catalogRefreshingProvider] so refresh chips can spin without swapping
  /// the whole catalogue back to a skeleton. Returns true on success so
  /// callers can show the right confirmation.
  Future<bool> refresh() async {
    final repository = ref.read(catalogRepositoryProvider);
    if (repository == null) {
      return false;
    }
    final refreshing = ref.read(catalogRefreshingProvider.notifier);
    refreshing.start();
    try {
      final result = await AsyncValue.guard(
        () => repository.load(forceRefresh: true),
      );
      // Ignore a late result if credentials switched repositories while the
      // refresh was in flight.
      if (ref.mounted &&
          identical(ref.read(catalogRepositoryProvider), repository)) {
        state = result;
      }
      return !result.hasError;
    } finally {
      if (ref.mounted) refreshing.stop();
    }
  }
}

/// True while a manual catalogue refresh is in flight.
class CatalogRefreshingController extends Notifier<bool> {
  @override
  bool build() => false;

  void start() => state = true;
  void stop() => state = false;
}

final catalogRefreshingProvider =
    NotifierProvider<CatalogRefreshingController, bool>(
      CatalogRefreshingController.new,
    );

/// Category filter used by the Live TV tab (null = all categories).
class LiveCategoryFilterController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? categoryId) => state = categoryId;
}

final liveCategoryFilterProvider =
    NotifierProvider<LiveCategoryFilterController, String?>(
      LiveCategoryFilterController.new,
    );

final providerSiteProvider = Provider<Uri?>((ref) {
  final credentials = ref.watch(
    credentialsProvider.select((state) => state.value),
  );
  if (credentials == null || credentials.isDemo) return null;
  final raw = credentials.kind == ProviderKind.m3u
      ? credentials.m3uUrl
      : credentials.serverUrl;
  final uri = Uri.tryParse(raw);
  if (uri == null || uri.host.isEmpty) return null;
  return uri.replace(path: '', query: '', fragment: '');
});

class SearchQueryController extends Notifier<String> {
  @override
  String build() => '';

  void update(String value) => state = value;

  void clear() => state = '';
}

final searchQueryProvider = NotifierProvider<SearchQueryController, String>(
  SearchQueryController.new,
);

final catalogCategoriesProvider = Provider<List<Category>>((ref) {
  final catalog = ref.watch(catalogProvider.select((state) => state.value));
  if (catalog == null) return const [];
  return categoriesFor(catalog);
});

final catalogCategoryNamesProvider = Provider<Map<String, String>>((ref) {
  final catalog = ref.watch(catalogProvider.select((state) => state.value));
  if (catalog == null) return const {};
  return {
    for (final category in catalog.categories)
      category.id: category.name.toLowerCase(),
  };
});

final catalogSearchNamesProvider = Provider<List<String>>((ref) {
  final catalog = ref.watch(catalogProvider.select((state) => state.value));
  if (catalog == null) return const [];
  return [for (final channel in catalog.channels) channel.name.toLowerCase()];
});

final searchResultsProvider = Provider<List<Channel>>((ref) {
  final term = ref.watch(searchQueryProvider).trim().toLowerCase();
  if (term.isEmpty) return const [];
  final catalog = ref.watch(catalogProvider.select((state) => state.value));
  if (catalog == null) return const [];
  final categoryNames = ref.watch(catalogCategoryNamesProvider);
  final channelNames = ref.watch(catalogSearchNamesProvider);
  final channels = catalog.channels;
  final number = int.tryParse(term);
  final matches = <Channel>[];
  for (var i = 0; i < channels.length; i++) {
    final channel = channels[i];
    if (channelNames[i].contains(term) ||
        (categoryNames[channel.categoryId]?.contains(term) ?? false) ||
        (number != null && channel.number == number)) {
      matches.add(channel);
    }
  }
  return matches;
});
