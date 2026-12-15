import 'package:flutter_test/flutter_test.dart';

import 'package:aurenda/features/catalog/domain/entities/catalog.dart';
import 'package:aurenda/features/catalog/domain/entities/iptv_credentials.dart';

void main() {
  group('maskedUsername', () {
    test('is empty when no username is stored', () {
      const credentials = IptvCredentials(kind: ProviderKind.xtream);
      expect(credentials.maskedUsername, '');
    });

    test('never reveals short usernames', () {
      const two = IptvCredentials(kind: ProviderKind.xtream, username: 'ab');
      const one = IptvCredentials(kind: ProviderKind.xtream, username: 'a');
      expect(two.maskedUsername, '••');
      expect(one.maskedUsername, '••');
    });

    test('keeps the first and last character of longer usernames', () {
      const credentials = IptvCredentials(
        kind: ProviderKind.xtream,
        username: 'viewer01',
      );
      final masked = credentials.maskedUsername;
      expect(masked.startsWith('v'), isTrue);
      expect(masked.endsWith('1'), isTrue);
      expect(masked.length, 'viewer01'.length);
      expect(masked.contains('iewe'), isFalse);
    });
  });

  group('displayHost', () {
    test('shows the host of an Xtream server URL', () {
      const credentials = IptvCredentials(
        kind: ProviderKind.xtream,
        serverUrl: 'http://panel.example.com:8080/get.php?username=a',
      );
      expect(credentials.displayHost, 'panel.example.com');
    });

    test('uses the playlist URL for M3U providers', () {
      const credentials = IptvCredentials(
        kind: ProviderKind.m3u,
        serverUrl: 'http://ignored.example',
        m3uUrl: 'https://playlist.example.org/list.m3u',
      );
      expect(credentials.displayHost, 'playlist.example.org');
    });

    test('falls back to the raw value when it is not a URL', () {
      const credentials = IptvCredentials(
        kind: ProviderKind.xtream,
        serverUrl: 'not a url',
      );
      expect(credentials.displayHost, 'not a url');
    });
  });

  test('json round-trip preserves every field', () {
    const original = IptvCredentials(
      kind: ProviderKind.m3u,
      serverUrl: 'http://s.example',
      username: 'user',
      password: 'secret',
      m3uUrl: 'http://s.example/list.m3u',
    );
    final restored = IptvCredentials.fromJson(original.toJson());
    expect(restored, original);
    expect(restored.hashCode, original.hashCode);
  });

  test('fromJson tolerates missing keys', () {
    final credentials = IptvCredentials.fromJson({'kind': 'demo'});
    expect(credentials.isDemo, isTrue);
    expect(credentials.serverUrl, '');
    expect(credentials.username, '');
    expect(credentials.password, '');
  });

  test('demo credentials are flagged as demo', () {
    expect(IptvCredentials.demo().isDemo, isTrue);
    expect(const IptvCredentials(kind: ProviderKind.xtream).isDemo, isFalse);
  });
}
