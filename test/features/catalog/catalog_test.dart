import 'package:flutter_test/flutter_test.dart';
import 'package:aurenda/features/catalog/data/catalog_builder.dart';
import 'package:aurenda/features/catalog/data/sources/xtream_source.dart';
import 'package:aurenda/features/catalog/domain/entities/catalog.dart';
import 'package:aurenda/features/catalog/domain/entities/category.dart';
import 'package:aurenda/features/catalog/domain/entities/channel.dart';
import 'package:aurenda/features/catalog/domain/usecases/search_channels.dart';
import 'package:aurenda/core/network/api_exception.dart';
import 'package:aurenda/core/utils/url_utils.dart';

void main() {
  group('Xtream mapping', () {
    test('maps a live stream payload with string and int fields', () {
      final channel = mapXtreamChannel({
        'num': '42',
        'name': '  Aurora News  ',
        'stream_type': 'live',
        'stream_id': 1203,
        'stream_icon': 'https://cdn.example/news.png',
        'epg_channel_id': 'aurora.news',
        'category_id': 7,
        'tv_archive': 1,
      });

      expect(channel.id, '1203');
      expect(channel.name, 'Aurora News');
      expect(channel.number, 42);
      expect(channel.categoryId, '7');
      expect(channel.logoUrl, 'https://cdn.example/news.png');
      expect(channel.epgChannelId, 'aurora.news');
      expect(channel.hasArchive, isTrue);
    });

    test('handles missing optional fields', () {
      final channel = mapXtreamChannel({'stream_id': 1, 'name': 'Minimal'});
      expect(channel.logoUrl, isNull);
      expect(channel.number, isNull);
      expect(channel.hasArchive, isFalse);
    });

    test('maps categories', () {
      final category = mapXtreamCategory({
        'category_id': '12',
        'category_name': 'Sports',
      });
      expect(category.id, '12');
      expect(category.name, 'Sports');
    });
  });

  group('buildCatalog', () {
    const session = ProviderSession(
      providerName: 'Test provider',
      kind: ProviderKind.xtream,
      isDemo: false,
      status: 'Active',
    );

    test(
      'creates an Other bucket for orphaned channels and sorts by number',
      () {
        final catalog = buildCatalog(
          session: session,
          categories: const [Category(id: 'news', name: 'News')],
          channels: const [
            Channel(id: 'b', name: 'Bravo', categoryId: 'news', number: 2),
            Channel(id: 'a', name: 'Alpha', categoryId: 'news', number: 1),
            Channel(id: 'x', name: 'Orphan', categoryId: 'missing'),
          ],
        );

        expect(catalog.channels.map((c) => c.name), [
          'Alpha',
          'Bravo',
          'Orphan',
        ]);
        expect(catalog.byCategory['news'], hasLength(2));
        expect(catalog.byCategory[kOtherCategoryId], hasLength(1));
        expect(catalog.categoryById(kOtherCategoryId)?.name, 'Other');
      },
    );

    test('featured picks lead channels across categories', () {
      final catalog = buildCatalog(
        session: session,
        categories: const [
          Category(id: 'a', name: 'A'),
          Category(id: 'b', name: 'B'),
        ],
        channels: const [
          Channel(id: 'a1', name: 'A1', categoryId: 'a', number: 1),
          Channel(id: 'a2', name: 'A2', categoryId: 'a', number: 2),
          Channel(id: 'b1', name: 'B1', categoryId: 'b', number: 3),
        ],
      );
      final featured = featuredChannels(catalog, limit: 2);
      expect(featured.map((c) => c.name), containsAll(['A1', 'B1']));
    });
  });

  group('searchChannels', () {
    const channels = [
      Channel(id: '1', name: 'Aurora News', categoryId: 'news', number: 101),
      Channel(id: '2', name: 'Apex Sports', categoryId: 'sports', number: 202),
      Channel(id: '3', name: 'Cinevault', categoryId: 'movies', number: 305),
    ];

    test('matches names case-insensitively', () {
      expect(searchChannels(channels, 'aurora').single.id, '1');
      expect(searchChannels(channels, 'SPORT').single.id, '2');
    });

    test('matches category names and channel numbers', () {
      const names = {'news': 'News', 'sports': 'Sports', 'movies': 'Movies'};
      expect(
        searchChannels(channels, 'movies', categoryNames: names).single.id,
        '3',
      );
      expect(searchChannels(channels, '202').single.id, '2');
    });

    test('returns empty for blank queries', () {
      expect(searchChannels(channels, '   '), isEmpty);
    });
  });

  group('url utils', () {
    test('normalises server addresses', () {
      expect(
        normalizeServerUrl('example.com:8080/'),
        'http://example.com:8080',
      );
      expect(
        normalizeServerUrl('https://tv.example.com///'),
        'https://tv.example.com',
      );
      expect(
        normalizeServerUrl('HTTP://TV.Example.com/'),
        'http://TV.Example.com',
      );
      expect(normalizeServerUrl('  '), '');
    });

    test('rejects unsupported schemes and malformed hosts', () {
      expect(
        () => normalizeServerUrl('ftp://tv.example.com'),
        throwsA(isA<ApiException>()),
      );
      expect(() => normalizeServerUrl('http://'), throwsA(isA<ApiException>()));
      expect(
        () => normalizeServerUrl('http://bad host'),
        throwsA(isA<ApiException>()),
      );
    });

    test('hashes deterministically', () {
      expect(stableHash('abc'), stableHash('abc'));
      expect(stableHash('abc'), isNot(stableHash('abd')));
    });

    test('slugifies group names for stable ids', () {
      expect(slugify('UK | News'), 'uk-news');
      expect(slugify('  '), 'uncategorised');
    });
  });
}
