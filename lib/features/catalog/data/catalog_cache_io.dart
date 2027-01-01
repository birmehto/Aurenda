import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show compute;
import 'package:path_provider/path_provider.dart';

import '../domain/entities/catalog.dart';
import '../domain/entities/category.dart';
import '../domain/entities/channel.dart';
import 'catalog_builder.dart';

class CachedCatalog {
  const CachedCatalog({required this.catalog, required this.savedAt});
  final Catalog catalog;
  final DateTime savedAt;
}

const int _cacheVersion = 1;
const int _isolateDecodeThresholdBytes = 32 * 1024;
const int _isolateEncodeThresholdChannels = 250;

CachedCatalog? _decodeCachedCatalog(String raw) {
  final decoded = jsonDecode(raw);
  if (decoded is! Map || decoded['version'] != _cacheVersion) return null;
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
        .map((item) => Category.fromJson(Map<String, dynamic>.from(item)))
        .toList(),
    channels: channels
        .whereType<Map>()
        .map((item) => Channel.fromJson(Map<String, dynamic>.from(item)))
        .toList(),
  );
  final savedAt = DateTime.tryParse(decoded['savedAt']?.toString() ?? '');
  if (savedAt == null) return null;
  return CachedCatalog(catalog: catalog, savedAt: savedAt);
}

String _encodeCachedCatalog(Catalog catalog) => jsonEncode({
  'version': _cacheVersion,
  'savedAt': DateTime.now().toIso8601String(),
  'session': catalog.session.toJson(),
  'categories': [for (final category in catalog.categories) category.toJson()],
  'channels': [for (final channel in catalog.channels) channel.toJson()],
});

/// Small JSON cache of the provider catalogue to make warm starts instant
/// and keep the app usable through brief outages.
///
/// Large catalogues are decoded and encoded on a background isolate so warm
/// launches never stall the UI thread.
class CatalogCache {
  CatalogCache({Future<Directory> Function()? directoryProvider})
    : _directoryProvider = directoryProvider ?? getApplicationSupportDirectory;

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
      final raw = await file.readAsString();
      if (raw.length > _isolateDecodeThresholdBytes) {
        return await compute(_decodeCachedCatalog, raw);
      }
      return _decodeCachedCatalog(raw);
    } catch (error) {
      return null;
    }
  }

  Future<void> write(String key, Catalog catalog) async {
    try {
      final file = await _fileFor(key);
      final payload = catalog.channels.length >= _isolateEncodeThresholdChannels
          ? await compute(_encodeCachedCatalog, catalog)
          : _encodeCachedCatalog(catalog);
      await file.writeAsString(payload, flush: true);
    } catch (_) {
      // Cache writes are best-effort.
    }
  }

  Future<void> clear() async {
    try {
      final directory = await _directory();
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
    } catch (_) {
      // Cache clears are best-effort.
    }
  }
}
