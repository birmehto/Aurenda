import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/catalog/domain/entities/iptv_credentials.dart';
import '../logging/app_logger.dart';

/// Credentials live only in the platform keystore (Android Keystore–backed
/// encrypted storage). They are never written to preferences or logs.
class SecureCredentialStore {
  SecureCredentialStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'aura.iptv.credentials.v1';
  static const _logger = AppLogger('secure');

  final FlutterSecureStorage _storage;

  Future<IptvCredentials?> read() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return IptvCredentials.fromJson(Map<String, dynamic>.from(decoded));
    } catch (error) {
      _logger.error('Unable to read stored credentials', error);
      return null;
    }
  }

  Future<void> save(IptvCredentials credentials) async {
    await _storage.write(key: _key, value: jsonEncode(credentials.toJson()));
    _logger.info(
      'Credentials saved to the platform keystore',
      detail: credentials.kind.name,
    );
  }

  Future<void> clear() async {
    await _storage.delete(key: _key);
    _logger.info('Credentials removed from the platform keystore');
  }
}
