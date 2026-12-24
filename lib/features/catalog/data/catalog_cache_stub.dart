import '../domain/entities/catalog.dart';

class CachedCatalog {
  const CachedCatalog({required this.catalog, required this.savedAt});
  final Catalog catalog;
  final DateTime savedAt;
}

/// No-op [CatalogCache] used on platforms without `dart:io` (such as Web).
class CatalogCache {
  CatalogCache({Object? directoryProvider});

  Future<CachedCatalog?> read(String key) async => null;

  Future<void> write(String key, Catalog catalog) async {}

  Future<void> clear() async {}
}
