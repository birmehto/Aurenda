import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:airlit/features/catalog/data/catalog_cache_io.dart';
import 'package:airlit/features/catalog/domain/entities/catalog.dart';
import 'package:airlit/features/catalog/domain/entities/category.dart';
import 'package:airlit/features/catalog/domain/entities/channel.dart';

void main() {
  test('round-trips large catalogues across the isolate threshold', () async {
    final tempDir = await Directory.systemTemp.createTemp('airlit_cache_test');
    addTearDown(() async {
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    final cache = CatalogCache(directoryProvider: () async => tempDir);
    final categories = [const Category(id: 'news', name: 'News', sortOrder: 0)];
    final channels = List<Channel>.generate(
      320,
      (index) => Channel(
        id: 'ch-$index',
        name: 'Channel $index HD',
        categoryId: 'news',
        number: index + 1,
        directStreamUrl: 'https://example.com/live/$index.m3u8',
      ),
    );
    final catalog = Catalog(
      categories: categories,
      channels: channels,
      byCategory: {'news': channels},
      session: const ProviderSession(
        providerName: 'Test Provider',
        kind: ProviderKind.m3u,
        isDemo: false,
        status: 'Active',
      ),
    );

    await cache.write('large-key', catalog);
    final restored = await cache.read('large-key');

    expect(restored, isNotNull);
    expect(restored!.catalog.channels.length, 320);
    expect(restored.catalog.session.providerName, 'Test Provider');
    expect(restored.catalog.categories.single.name, 'News');

    await cache.clear();
    expect(await cache.read('large-key'), isNull);
  });
}
