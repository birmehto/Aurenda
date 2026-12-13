import 'package:meta/meta.dart';

import 'catalog.dart';

/// The credentials needed to reach an IPTV provider.
///
/// Serialised only into platform secure storage (Android Keystore-backed)
/// and never logged or bundled with the application.
@immutable
class IptvCredentials {
  const IptvCredentials({
    required this.kind,
    this.serverUrl = '',
    this.username = '',
    this.password = '',
    this.m3uUrl = '',
  });

  final ProviderKind kind;
  final String serverUrl;
  final String username;
  final String password;
  final String m3uUrl;

  factory IptvCredentials.demo() =>
      const IptvCredentials(kind: ProviderKind.demo);

  bool get isDemo => kind == ProviderKind.demo;

  String get maskedUsername {
    if (username.isEmpty) return '';
    if (username.length <= 2) return '••';
    return '${username[0]}${'•' * (username.length - 2)}${username[username.length - 1]}';
  }

  /// Host only — safe to display in settings.
  String get displayHost {
    final raw = kind == ProviderKind.m3u ? m3uUrl : serverUrl;
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.host.isEmpty) return raw;
    return uri.host;
  }

  factory IptvCredentials.fromJson(Map<String, dynamic> json) =>
      IptvCredentials(
        kind: ProviderKind.values.byName(json['kind'] as String),
        serverUrl: json['serverUrl'] as String? ?? '',
        username: json['username'] as String? ?? '',
        password: json['password'] as String? ?? '',
        m3uUrl: json['m3uUrl'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'serverUrl': serverUrl,
    'username': username,
    'password': password,
    'm3uUrl': m3uUrl,
  };

  @override
  bool operator ==(Object other) =>
      other is IptvCredentials &&
      other.kind == kind &&
      other.serverUrl == serverUrl &&
      other.username == username &&
      other.password == password &&
      other.m3uUrl == m3uUrl;

  @override
  int get hashCode => Object.hash(kind, serverUrl, username, password, m3uUrl);
}
