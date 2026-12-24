import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Thin typed wrapper around SharedPreferences for non-secret app state.
class AppPreferences {
  AppPreferences(this._prefs);

  final SharedPreferences _prefs;

  static const _favoritesKey = 'aura.favorites.v1';
  static const _historyKey = 'aura.history.v1';
  static const _settingsKey = 'aura.settings.v1';
  static const _searchesKey = 'aura.searches.v1';
  static const _publicProviderUrlKey = 'aura.provider.public_url.v1';
  static const _connectCountryKey = 'aura.connect.country.v1';
  static const _connectCategoryKey = 'aura.connect.category.v1';

  /// Stores a non-secret public M3U playlist URL so users are not sent back to
  /// the Connect screen on platforms where the OS keyring is unavailable.
  String? readPublicProviderUrl() => _prefs.getString(_publicProviderUrlKey);

  Future<void> writePublicProviderUrl(String url) =>
      _prefs.setString(_publicProviderUrlKey, url);

  Future<void> clearPublicProviderUrl() => _prefs.remove(_publicProviderUrlKey);

  String readConnectCountry() => _prefs.getString(_connectCountryKey) ?? 'in';

  Future<void> writeConnectCountry(String country) =>
      _prefs.setString(_connectCountryKey, country);

  String? readConnectCategory() => _prefs.getString(_connectCategoryKey);

  Future<void> writeConnectCategory(String? category) =>
      category == null || category.isEmpty
      ? _prefs.remove(_connectCategoryKey)
      : _prefs.setString(_connectCategoryKey, category);

  List<String> readFavorites() =>
      _prefs.getStringList(_favoritesKey) ?? const [];

  Future<void> writeFavorites(Iterable<String> ids) =>
      _prefs.setStringList(_favoritesKey, ids.toList(growable: false));

  List<String> readHistory() => _prefs.getStringList(_historyKey) ?? const [];

  Future<void> writeHistory(Iterable<String> ids) =>
      _prefs.setStringList(_historyKey, ids.toList(growable: false));

  List<String> readSearches() => _prefs.getStringList(_searchesKey) ?? const [];

  Future<void> writeSearches(Iterable<String> terms) =>
      _prefs.setStringList(_searchesKey, terms.toList(growable: false));

  Map<String, dynamic> readSettings() {
    final raw = _prefs.getString(_settingsKey);
    if (raw == null) return const {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : const {};
    } catch (_) {
      return const {};
    }
  }

  Future<void> writeSettings(Map<String, dynamic> settings) =>
      _prefs.setString(_settingsKey, jsonEncode(settings));

  Future<void> clearPersonalisation() async {
    await _prefs.remove(_favoritesKey);
    await _prefs.remove(_historyKey);
    await _prefs.remove(_searchesKey);
  }
}
