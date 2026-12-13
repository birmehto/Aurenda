/// iptv-org publishes community-maintained M3U playlists by country and by
/// category. They are free and require no account, so they double as the
/// default catalogue for anyone who has not connected a provider yet.
class PublicPlaylists {
  const PublicPlaylists._();

  static const String baseUrl = 'https://iptv-org.github.io/iptv';

  static const List<PublicPlaylistOption> countries = [
    PublicPlaylistOption(code: 'in', name: 'India'),
    PublicPlaylistOption(code: 'us', name: 'United States'),
    PublicPlaylistOption(code: 'uk', name: 'United Kingdom'),
    PublicPlaylistOption(code: 'ca', name: 'Canada'),
    PublicPlaylistOption(code: 'au', name: 'Australia'),
    PublicPlaylistOption(code: 'ae', name: 'United Arab Emirates'),
    PublicPlaylistOption(code: 'sa', name: 'Saudi Arabia'),
    PublicPlaylistOption(code: 'pk', name: 'Pakistan'),
    PublicPlaylistOption(code: 'bd', name: 'Bangladesh'),
    PublicPlaylistOption(code: 'np', name: 'Nepal'),
    PublicPlaylistOption(code: 'lk', name: 'Sri Lanka'),
    PublicPlaylistOption(code: 'sg', name: 'Singapore'),
    PublicPlaylistOption(code: 'id', name: 'Indonesia'),
    PublicPlaylistOption(code: 'ph', name: 'Philippines'),
    PublicPlaylistOption(code: 'de', name: 'Germany'),
    PublicPlaylistOption(code: 'fr', name: 'France'),
    PublicPlaylistOption(code: 'es', name: 'Spain'),
    PublicPlaylistOption(code: 'it', name: 'Italy'),
    PublicPlaylistOption(code: 'nl', name: 'Netherlands'),
    PublicPlaylistOption(code: 'tr', name: 'Turkey'),
    PublicPlaylistOption(code: 'br', name: 'Brazil'),
    PublicPlaylistOption(code: 'mx', name: 'Mexico'),
    PublicPlaylistOption(code: 'za', name: 'South Africa'),
    PublicPlaylistOption(code: 'ng', name: 'Nigeria'),
  ];

  static const List<PublicPlaylistOption> categories = [
    PublicPlaylistOption(code: 'news', name: 'News'),
    PublicPlaylistOption(code: 'sports', name: 'Sports'),
    PublicPlaylistOption(code: 'movies', name: 'Movies'),
    PublicPlaylistOption(code: 'music', name: 'Music'),
    PublicPlaylistOption(code: 'kids', name: 'Kids'),
    PublicPlaylistOption(code: 'documentary', name: 'Documentaries'),
    PublicPlaylistOption(code: 'entertainment', name: 'Entertainment'),
    PublicPlaylistOption(code: 'lifestyle', name: 'Lifestyle'),
    PublicPlaylistOption(code: 'education', name: 'Education'),
    PublicPlaylistOption(code: 'religious', name: 'Religious'),
  ];

  static String countryUrl(String code) => '$baseUrl/countries/$code.m3u';

  static String categoryUrl(String slug) => '$baseUrl/categories/$slug.m3u';

  static String get allUrl => '$baseUrl/index.m3u';

  static String urlFor({String? country, String? category}) {
    if (category != null && category.isNotEmpty) {
      return categoryUrl(category);
    }
    if (country != null && country.isNotEmpty) {
      return countryUrl(country);
    }
    return allUrl;
  }

  static String labelFor({String? country, String? category}) {
    if (category != null && category.isNotEmpty) {
      final match = categories.where((option) => option.code == category);
      return '${match.isEmpty ? category : match.first.name} · Worldwide';
    }
    if (country != null && country.isNotEmpty) {
      final match = countries.where((option) => option.code == country);
      return match.isEmpty ? country : match.first.name;
    }
    return 'All countries';
  }
}

class PublicPlaylistOption {
  const PublicPlaylistOption({required this.code, required this.name});
  final String code;
  final String name;
}
