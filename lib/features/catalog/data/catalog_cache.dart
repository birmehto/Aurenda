import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../../../core/logging/app_logger.dart';
import '../domain/entities/catalog.dart';
import '../domain/entities/category.dart';
import '../domain/entities/channel.dart';
import 'catalog_builder.dart';

class CachedCatalog {
  const CachedCatalog({required this.catalog, required this.savedAt});
  final Catalog catalog;
  final DateTime savedAt;
}

/// Small JSON cache of the provider catalogue to make warm starts instant
/// and keep the app usable through brief outages.
class CatalogCache {
  CatalogCache({Future<Directory> Function()? directoryProvider})
    : _directoryProvider = directoryProvider ?? getApplicationSupportDirectory;

  static const int _version = 1;
  static const _logger = AppLogger('cache');

  final Future<Directory> Function() _directoryProvider;

  Future<Directory> _directory() async {
    final base = await _directoryProvider();
    final directory = Directory('${base.path}/catalog');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<File> _fileFor(String key) async {
    final directory = await _directory();
    return File('${directory.path}/$key.json');
  }

  Future<CachedCatalog?> read(String key) async {
    try {
      final file = await _fileFor(key);
      if (!await file.exists()) return null;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map || decoded['version'] != _version) return null;
      final session = decoded['session'];
      final categories = decoded['categories'];
      final channels = decoded['channels'];
      if (session is! Map || categories is! List || channels is! List) {
        return null;
      }
      final catalog = buildCatalog(
        session: ProviderSession.fromJson(Map<String, dynamic>.from(session)),
        categories: categories
            .whereType<Map>()
            .map((raw) => Category.fromJson(Map<String, dynamic>.from(raw)))
            .toList(),
        channels: channels
            .whereType<Map>()
            .map((raw) => Channel.fromJson(Map<String, dynamic>.from(raw)))
            .toList(),
      );
      final savedAt = DateTime.tryParse(decoded['savedAt']?.toString() ?? '');
      if (savedAt == null) return null;
      return CachedCatalog(catalog: catalog, savedAt: savedAt);
    } catch (error) {
      _logger.warn('Catalogue cache read failed', error: error);
      return null;
    }
  }

  Future<void> write(String key, Catalog catalog) async {
    try {
      final file = await _fileFor(key);
      final payload = jsonEncode({
        'version': _version,
        'savedAt': DateTime.now().toIso8601String(),
        'session': catalog.session.toJson(),
        'categories': [
          for (final category in catalog.categories) category.toJson(),
        ],
        'channels': [for (final channel in catalog.channels) channel.toJson()],
      });
      await file.writeAsString(payload, flush: true);
      _logger.debug('Catalogue cached', '${catalog.channels.length} channels');
    } catch (error) {
      _logger.warn('Catalogue cache write failed', error: error);
    }
  }

  Future<void> clear() async {
    try {
      final directory = await _directory();
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
      _logger.debug('Catalogue cache cleared');
    } catch (error) {
      _logger.warn('Catalogue cache clear failed', error: error);
    }
  }
}
