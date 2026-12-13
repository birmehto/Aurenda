import '../domain/entities/catalog.dart';
import '../domain/entities/category.dart';
import '../domain/entities/channel.dart';

/// A curated, rights-safe demo catalogue backed by public test streams, so
/// the experience is fully explorable before real credentials are supplied.
abstract final class DemoCatalog {
  static const _streams = [
    'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8',
    'https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_fmp4/master.m3u8',
    'https://demo.unified-streaming.com/k8s/features/stable/video/tears-of-steel/tears-of-steel.ism/.m3u8',
    'https://storage.googleapis.com/shaka-demo-assets/angel-one-hls/hls.m3u8',
    'https://storage.googleapis.com/shaka-demo-assets/bbb-dark-truths-hls/hls.m3u8',
    'https://test-streams.mux.dev/pts_shift/master.m3u8',
    'https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_ts/master.m3u8',
    'https://test-streams.mux.dev/dai-discontinuity-deltatre/manifest.m3u8',
  ];

  static const _groups = <String, List<String>>{
    'news': [
      'Aurora News 24',
      'Meridian World',
      'Pulse Business',
      'Metro Report',
      'Global Desk',
    ],
    'sports': [
      'Apex Sports 1',
      'Apex Sports 2',
      'Velocity Motors',
      'Court Side',
      'Summit Outdoors',
    ],
    'entertainment': [
      'Nova One',
      'Studio 8',
      'Lumen Comedy',
      'Spotlight Reality',
      'Backlot Classics',
    ],
    'movies': [
      'Cinevault',
      'Midnight Noir',
      'Silver Screen HD',
      'Action Arena',
      'Retro Reels',
    ],
    'music': [
      'Wave FM TV',
      'Bassline',
      'Acoustic Room',
      'Club Anthem',
      'Vinyl Gold',
    ],
    'kids': ['Tiny Worlds', 'Rocket Club', 'Story Garden', 'Pixel Pals'],
    'documentaries': ['Terra HD', 'Deep Blue', 'History Vault', 'Cosmos Now'],
    'international': [
      'Sakura TV',
      'Canal Luna',
      'Bharat Live',
      'Nordic One',
      'Desert Nights',
    ],
  };

  static const _groupNames = {
    'news': 'News',
    'sports': 'Sports',
    'entertainment': 'Entertainment',
    'movies': 'Movies',
    'music': 'Music',
    'kids': 'Kids',
    'documentaries': 'Documentaries',
    'international': 'International',
  };

  static List<Category> get categories => [
    for (var i = 0; i < _groupNames.length; i++)
      Category(
        id: _groupNames.keys.elementAt(i),
        name: _groupNames.values.elementAt(i),
        sortOrder: i,
      ),
  ];

  static List<Channel> get channels {
    final result = <Channel>[];
    var index = 0;
    var number = 101;
    for (final entry in _groups.entries) {
      for (final name in entry.value) {
        result.add(
          Channel(
            id: 'demo-${entry.key}-$index',
            name: name,
            categoryId: entry.key,
            number: number,
            directStreamUrl: _streams[index % _streams.length],
          ),
        );
        index++;
        number++;
      }
    }
    return result;
  }

  static const ProviderSession session = ProviderSession(
    providerName: 'Aurenda Demo Library',
    kind: ProviderKind.demo,
    isDemo: true,
    status: 'Active',
    username: 'demo',
    maxConnections: 1,
    activeConnections: 0,
    timezone: 'UTC',
  );
}
