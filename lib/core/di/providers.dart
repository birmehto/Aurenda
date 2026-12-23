import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_env.dart';
import '../utils/device_profile.dart';
import '../../features/search/application/search_history_controller.dart';
import '../../features/catalog/data/catalog_cache.dart';
import '../../features/catalog/data/repositories/demo_catalog_repository.dart';
import '../../features/catalog/data/repositories/remote_catalog_repository.dart';
import '../../features/catalog/data/sources/demo_source.dart';
import '../../features/catalog/data/sources/iptv_source.dart';
import '../../features/catalog/data/sources/m3u_source.dart';
import '../../features/catalog/data/sources/xtream_source.dart';
import '../../features/catalog/domain/entities/catalog.dart';
import '../../features/catalog/domain/entities/iptv_credentials.dart';
import '../../features/catalog/domain/repositories/catalog_repository.dart';
import '../../features/catalog/domain/usecases/search_channels.dart';
import '../../features/catalog/domain/entities/channel.dart';
import '../../features/favorites/favorites_controller.dart';
import '../../features/history/history_controller.dart';
import '../../features/settings/application/settings_controller.dart';
import '../../features/settings/domain/app_settings.dart';
import '../logging/app_logger.dart';
import '../storage/app_preferences.dart';
import '../storage/secure_credential_store.dart';

/// Overridden in `main()` after `SharedPreferences` is loaded, so the first
/// frame already has local state and there is no read-after-build flash.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) =>
      throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

final appPreferencesProvider = Provider<AppPreferences>(
  (ref) => AppPreferences(ref.watch(sharedPreferencesProvider)),
);

final secureStoreProvider = Provider<SecureCredentialStore>(
  (ref) => SecureCredentialStore(),
);

final catalogCacheProvider = Provider<CatalogCache>((ref) => CatalogCache());

/// Bumped when the user connects or disconnects a provider. The catalogue
/// watches it so a re-connect reloads even when the stored credentials end up
/// equal to the previous ones.
final providerEpochProvider = NotifierProvider<ProviderEpochController, int>(
  ProviderEpochController.new,
);

class ProviderEpochController extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state = state + 1;
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

final favoritesProvider = NotifierProvider<FavoritesController, Set<String>>(
  FavoritesController.new,
);

final historyProvider = NotifierProvider<HistoryController, List<String>>(
  HistoryController.new,
);

/// Resolves stored or build-time credentials on startup.
final credentialsProvider =
    AsyncNotifierProvider<CredentialsController, IptvCredentials?>(
      CredentialsController.new,
      retry: (retryCount, error) => null,
    );

class CredentialsController extends AsyncNotifier<IptvCredentials?> {
  static const _logger = AppLogger('provider');

  @override
  Future<IptvCredentials?> build() async {
    if (AppEnv.forceDemo) return IptvCredentials.demo();
    final stored = await ref.read(secureStoreProvider).read();
    if (stored != null) {
      _logger.info(
        'Restored saved provider',
        detail: '${stored.kind.name} · ${stored.displayHost}',
      );
      return stored;
    }
    if (AppEnv.hasXtreamCredentials) {
      _logger.info('Using build-time Xtream credentials');
      return IptvCredentials(
        kind: ProviderKind.xtream,
        serverUrl: AppEnv.baseUrl,
        username: AppEnv.username,
        password: AppEnv.password,
      );
    }
    if (AppEnv.hasM3uPlaylist) {
      _logger.info('Using build-time M3U playlist');
      return IptvCredentials(kind: ProviderKind.m3u, m3uUrl: AppEnv.m3uUrl);
    }
    _logger.info('No provider configured yet');
    return null;
  }

  Future<void> connect(IptvCredentials credentials) async {
    _logger.info(
      'Saving provider credentials',
      detail: '${credentials.kind.name} · ${credentials.displayHost}',
    );
    await ref.read(secureStoreProvider).save(credentials);
    await ref.read(catalogCacheProvider).clear();
    if (!ref.mounted) return;
    state = AsyncData(credentials);
    ref.read(providerEpochProvider.notifier).bump();
    ref.invalidate(favoritesProvider);
    ref.invalidate(historyProvider);
  }

  Future<void> useDemo() => connect(IptvCredentials.demo());

  Future<void> disconnect() async {
    _logger.info('Provider credentials removed');
    await ref.read(secureStoreProvider).clear();
    await ref.read(catalogCacheProvider).clear();
    if (!ref.mounted) return;
    state = const AsyncData(null);
    ref.read(providerEpochProvider.notifier).bump();
  }
}

/// Repository for the active provider. Null while unauthenticated.
final catalogRepositoryProvider = Provider<CatalogRepository?>((ref) {
  final credentials = ref.watch(credentialsProvider).value;
  if (credentials == null) return null;
  if (credentials.isDemo) {
    return DemoCatalogRepository();
  }
  final IptvSource source = switch (credentials.kind) {
    ProviderKind.xtream => XtreamSource(credentials: credentials),
    ProviderKind.m3u => M3uSource(credentials: credentials),
    ProviderKind.demo => DemoSource(),
  };
  return RemoteCatalogRepository(
    source: source,
    cache: ref.watch(catalogCacheProvider),
  );
});

final catalogProvider = AsyncNotifierProvider<CatalogController, Catalog>(
  CatalogController.new,
  retry: (retryCount, error) => null,
);

class CatalogController extends AsyncNotifier<Catalog> {
  static const _logger = AppLogger('catalog');

  @override
  Future<Catalog> build() async {
    ref.watch(providerEpochProvider);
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
      _logger.warn('Refresh requested without a provider');
      return false;
    }
    _logger.info('Channel library refresh started');
    final refreshing = ref.read(catalogRefreshingProvider.notifier);
    refreshing.start();
    try {
      final result = await AsyncValue.guard(
        () => repository.load(forceRefresh: true),
      );
      if (ref.mounted) state = result;
      result.when(
        data: (catalog) => _logger.info(
          'Channel library refreshed',
          detail:
              '${catalog.channels.length} channels · ${catalog.categories.length} categories',
        ),
        error: (error, _) =>
            _logger.warn('Channel library refresh failed', error: error),
        loading: () {},
      );
      return !result.hasError;
    } finally {
      refreshing.stop();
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

final searchHistoryProvider =
    NotifierProvider<SearchHistoryController, List<String>>(
      SearchHistoryController.new,
    );

final deviceProfileProvider = Provider<DeviceProfile>(
  (ref) => const DeviceProfile(),
);

final packageInfoProvider = FutureProvider<PackageInfo>(
  (ref) => PackageInfo.fromPlatform(),
);

final providerSiteProvider = Provider<Uri?>((ref) {
  final credentials = ref.watch(credentialsProvider).value;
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

final searchResultsProvider = Provider<List<Channel>>((ref) {
  final query = ref.watch(searchQueryProvider);
  if (query.trim().isEmpty) return const [];
  final catalog = ref.watch(catalogProvider).value;
  if (catalog == null) return const [];
  final categoryNames = {
    for (final category in catalog.categories) category.id: category.name,
  };
  return searchChannels(catalog.channels, query, categoryNames: categoryNames);
});
