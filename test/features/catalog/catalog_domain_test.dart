import 'package:flutter_test/flutter_test.dart';

import 'package:aurenda/features/catalog/domain/entities/catalog.dart';
import 'package:aurenda/features/catalog/domain/entities/category.dart';
import 'package:aurenda/features/catalog/domain/entities/channel.dart';

ProviderSession _session({String? status}) => ProviderSession(
  providerName: 'Panel',
  kind: ProviderKind.xtream,
  isDemo: false,
  status: status,
);

Catalog _catalog() {
  const news = Category(id: 'news', name: 'News');
  const music = Category(id: 'music', name: 'Music');
  const empty = Category(id: 'empty', name: 'Empty');
  const channels = <Channel>[
    Channel(id: 'a', name: 'Alpha News', categoryId: 'news', number: 1),
    Channel(id: 'b', name: 'Beta News', categoryId: 'news', number: 2),
    Channel(id: 'c', name: 'Gamma Music', categoryId: 'music', number: 3),
  ];
  return Catalog(
    categories: const [news, music, empty],
    channels: channels,
    byCategory: {
      'news': [channels[0], channels[1]],
      'music': [channels[2]],
    },
    session: _session(),
  );
}

void main() {
  group('Catalog', () {
    test('looks categories and channels up by id', () {
      final catalog = _catalog();
      expect(catalog.categoryById('news')?.name, 'News');
      expect(catalog.categoryById('missing'), isNull);
      expect(catalog.channelById('b')?.name, 'Beta News');
      expect(catalog.channelById('nope'), isNull);
    });

    test('falls back to a readable category name', () {
      final catalog = _catalog();
      expect(catalog.categoryName('music'), 'Music');
      expect(catalog.categoryName('unknown'), 'Uncategorised');
    });

    test('channelsIn returns the category slice or everything', () {
      final catalog = _catalog();
      expect(catalog.channelsIn(null), hasLength(3));
      expect(catalog.channelsIn('news').map((c) => c.id), ['a', 'b']);
      expect(catalog.channelsIn('empty'), isEmpty);
      expect(catalog.channelsIn('missing'), isEmpty);
    });

    test('populatedCategories drops categories with no channels', () {
      final catalog = _catalog();
      expect(catalog.populatedCategories.map((c) => c.id), ['news', 'music']);
    });

    test('isEmpty reflects the channel list', () {
      expect(_catalog().isEmpty, isFalse);
      expect(
        const Catalog(
          categories: [],
          channels: [],
          byCategory: {},
          session: ProviderSession(
            providerName: 'x',
            kind: ProviderKind.demo,
            isDemo: true,
          ),
        ).isEmpty,
        isTrue,
      );
    });
  });

  group('ProviderSession', () {
    test('is active when the provider says so, or for the demo library', () {
      expect(_session(status: 'Active').isActive, isTrue);
      expect(_session(status: 'EXPIRED').isActive, isFalse);
      expect(_session().isActive, isFalse);
      expect(
        const ProviderSession(
          providerName: 'demo',
          kind: ProviderKind.demo,
          isDemo: true,
        ).isActive,
        isTrue,
      );
    });

    test('round-trips through json, including optional fields', () {
      final session = ProviderSession(
        providerName: 'Panel',
        kind: ProviderKind.m3u,
        isDemo: false,
        username: 'viewer',
        status: 'Active',
        expiresAt: DateTime.utc(2027, 1, 2, 3, 4),
        maxConnections: 2,
        activeConnections: 1,
        timezone: 'Asia/Kolkata',
      );
      final restored = ProviderSession.fromJson(session.toJson());
      expect(restored.providerName, 'Panel');
      expect(restored.kind, ProviderKind.m3u);
      expect(restored.expiresAt, session.expiresAt);
      expect(restored.maxConnections, 2);
      expect(restored.activeConnections, 1);
      expect(restored.timezone, 'Asia/Kolkata');
    });

    test('fromJson survives a missing expiry and unknown kind', () {
      final session = ProviderSession.fromJson({
        'providerName': 'Panel',
        'kind': 'demo',
        'expiresAt': 'not-a-date',
      });
      expect(session.expiresAt, isNull);
      expect(session.isDemo, isFalse);
    });
  });
}
