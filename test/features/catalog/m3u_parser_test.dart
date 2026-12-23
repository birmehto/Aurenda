import 'package:flutter_test/flutter_test.dart';
import 'package:aurenda/features/catalog/data/sources/m3u_parser.dart';

void main() {
  group('parseM3uPlaylist', () {
    const playlist = '''
#EXTM3U
#EXTINF:-1 tvg-id="bbc1" tvg-logo="https://cdn.example/bbc.png" group-title="UK, News",BBC One HD
http://example.com/live/bbc.m3u8
#EXTINF:-1 group-title="Sports" tvg-chno="5",Sky Sports, F1
#EXTVLCOPT:http-user-agent=Aurenda
https://example.com/live/f1.m3u8
#EXTGRP:Movies
#EXTINF:-1,Canal+ Cinema
http://example.com/live/canal.ts
''';

    test('reads channels, categories and attributes', () {
      final parsed = parseM3uPlaylist(playlist);

      expect(parsed.channels, hasLength(3));
      expect(parsed.categories, hasLength(3));
      expect(
        parsed.categories.map((c) => c.name),
        containsAll(['UK, News', 'Sports', 'Movies']),
      );

      final bbc = parsed.channels.first;
      expect(bbc.name, 'BBC One HD');
      expect(bbc.logoUrl, 'https://cdn.example/bbc.png');
      expect(bbc.epgChannelId, 'bbc1');
      expect(bbc.directStreamUrl, 'http://example.com/live/bbc.m3u8');
      expect(bbc.categoryId, parsed.categories.first.id);

      final f1 = parsed.channels[1];
      expect(f1.name, 'Sky Sports, F1');
      expect(f1.number, 5);
      expect(f1.categoryId, parsed.categories[1].id);

      final canal = parsed.channels[2];
      expect(canal.name, 'Canal+ Cinema');
      expect(canal.categoryId, parsed.categories[2].id);
      expect(canal.directStreamUrl, 'http://example.com/live/canal.ts');
    });

    test('skips entries without a playable URL', () {
      const broken = '''
#EXTM3U
#EXTINF:-1,Broken channel
not-a-url
#EXTINF:-1,Working
http://example.com/ok.m3u8
''';
      final parsed = parseM3uPlaylist(broken);
      expect(parsed.channels, hasLength(1));
      expect(parsed.channels.single.name, 'Working');
    });

    test('gives duplicate URLs distinct ids', () {
      const duplicate = '''
#EXTM3U
#EXTINF:-1,One
http://example.com/same.m3u8
#EXTINF:-1,Two
http://example.com/same.m3u8
''';
      final parsed = parseM3uPlaylist(duplicate);
      expect(parsed.channels, hasLength(2));
      expect(parsed.channels.map((c) => c.id).toSet(), hasLength(2));
    });

    test('falls back to a generated name when title is empty', () {
      const empty = '''
#EXTM3U
#EXTINF:-1 group-title="News",
http://example.com/live.m3u8
''';
      final parsed = parseM3uPlaylist(empty);
      expect(parsed.channels.single.name, isNotEmpty);
    });

    test('strips trailing quality suffix from the display name', () {
      const playlist = '''
#EXTM3U
#EXTINF:-1 tvg-logo="https://example.com/logo.png" group-title="Religious",Aastha (576p)
http://example.com/aastha.m3u8
#EXTINF:-1 group-title="Movies",Some Channel [HD] (1080p)
http://example.com/movie.m3u8
''';
      final parsed = parseM3uPlaylist(playlist);
      expect(parsed.channels.map((c) => c.name), [
        'Aastha',
        'Some Channel [HD]',
      ]);
    });

    test('returns empty result for empty input', () {
      expect(parseM3uPlaylist('').channels, isEmpty);
      expect(parseM3uPlaylist('not a playlist').channels, isEmpty);
    });

    test('scopes EXTGRP to one entry instead of leaking it forward', () {
      const grouped = '''
#EXTM3U
#EXTGRP:Movies
#EXTINF:-1,First
http://example.com/1.m3u8
#EXTINF:-1,Second
http://example.com/2.m3u8
#EXTGRP:News
#EXTINF:-1,Third
http://example.com/3.m3u8
#EXTINF:-1,Fourth
http://example.com/4.m3u8
''';
      final parsed = parseM3uPlaylist(grouped);
      String categoryOf(String name) => parsed.categories
          .firstWhere(
            (category) =>
                category.id ==
                parsed.channels
                    .firstWhere((channel) => channel.name == name)
                    .categoryId,
          )
          .name;

      expect(categoryOf('First'), 'Movies');
      expect(categoryOf('Second'), 'Uncategorised');
      expect(categoryOf('Third'), 'News');
      expect(categoryOf('Fourth'), 'Uncategorised');
      expect(parsed.categories.map((c) => c.name), [
        'Movies',
        'Uncategorised',
        'News',
      ]);
    });

    test('applies EXTGRP placed between EXTINF and its URL', () {
      const grouped = '''
#EXTM3U
#EXTINF:-1,First
#EXTGRP:Sports
http://example.com/1.m3u8
#EXTINF:-1,Second
http://example.com/2.m3u8
''';
      final parsed = parseM3uPlaylist(grouped);
      final names = {
        for (final category in parsed.categories) category.id: category.name,
      };
      expect(names[parsed.channels[0].categoryId], 'Sports');
      expect(names[parsed.channels[1].categoryId], 'Uncategorised');
    });

    test('handles a UTF-8 BOM and whitespace before the duration', () {
      const playlist =
          '\uFEFF#EXTINF: -1,Leading Space\n'
          'http://example.com/leading.m3u8\n';
      final parsed = parseM3uPlaylist(playlist);
      expect(parsed.channels.single.name, 'Leading Space');
    });
  });
}
