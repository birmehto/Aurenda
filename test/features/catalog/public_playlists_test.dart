import 'package:flutter_test/flutter_test.dart';
import 'package:aurenda/core/config/public_playlists.dart';

void main() {
  group('PublicPlaylists', () {
    test('builds country and category playlists', () {
      expect(
        PublicPlaylists.urlFor(country: 'in'),
        'https://iptv-org.github.io/iptv/countries/in.m3u',
      );
      expect(
        PublicPlaylists.urlFor(category: 'news'),
        'https://iptv-org.github.io/iptv/categories/news.m3u',
      );
      expect(PublicPlaylists.urlFor(), PublicPlaylists.allUrl);
    });

    test('category takes precedence over country', () {
      expect(
        PublicPlaylists.urlFor(country: 'us', category: 'sports'),
        'https://iptv-org.github.io/iptv/categories/sports.m3u',
      );
    });

    test('labels the selection for the connect screen', () {
      expect(PublicPlaylists.labelFor(country: 'in'), 'India');
      expect(PublicPlaylists.labelFor(category: 'kids'), 'Kids · Worldwide');
      expect(PublicPlaylists.labelFor(), 'All countries');
    });
  });
}
