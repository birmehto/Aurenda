import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aurenda/core/network/api_exception.dart';
import 'package:aurenda/features/catalog/data/sources/xtream_source.dart';
import 'package:aurenda/features/catalog/domain/entities/catalog.dart';
import 'package:aurenda/features/catalog/domain/entities/channel.dart';
import 'package:aurenda/features/catalog/domain/entities/iptv_credentials.dart';

import '../../support/fake_http_adapter.dart';

const _credentials = IptvCredentials(
  kind: ProviderKind.xtream,
  serverUrl: 'http://panel.example:8080/',
  username: 'user',
  password: 'pass',
);

XtreamSource _source(FakeHttpAdapter adapter) {
  final dio = Dio()..httpClientAdapter = adapter;
  return XtreamSource(credentials: _credentials, dio: dio);
}

void main() {
  group('parseAllowedOutputFormats', () {
    test('normalises list values and removes empties', () {
      expect(parseAllowedOutputFormats(['M3U8 ', ' ts', '', null]), [
        'm3u8',
        'ts',
      ]);
    });

    test('accepts a comma-separated string', () {
      expect(parseAllowedOutputFormats('ts, m3u8'), ['ts', 'm3u8']);
    });

    test('returns empty for unexpected shapes without throwing', () {
      expect(parseAllowedOutputFormats({'bad': true}), isEmpty);
      expect(parseAllowedOutputFormats(null), isEmpty);
      expect(parseAllowedOutputFormats(42), isEmpty);
    });
  });

  test(
    'action endpoints report an auth rejection instead of empty data',
    () async {
      final adapter = FakeHttpAdapter(
        (_) => (
          status: 200,
          body: jsonEncode({
            'user_info': {'auth': 0, 'message': 'Subscription expired'},
          }),
        ),
      );
      final source = _source(adapter);

      await expectLater(
        source.fetchCategories(),
        throwsA(
          isA<ApiException>()
              .having((error) => error.kind, 'kind', ApiErrorKind.auth)
              .having(
                (error) => error.message,
                'message',
                'Subscription expired',
              ),
        ),
      );
    },
  );

  test('authenticate tolerates malformed allowed_output_formats', () async {
    final adapter = FakeHttpAdapter(
      (_) => (
        status: 200,
        body: jsonEncode({
          'user_info': {
            'auth': 1,
            'status': 'Active',
            'username': 'user',
            'allowed_output_formats': {'unexpected': true},
          },
          'server_info': {'url': 'panel.example:8080'},
        }),
      ),
    );
    final source = _source(adapter);

    final session = await source.authenticate();
    expect(session.providerName, 'panel.example:8080');
    expect(session.isActive, isTrue);

    final playback = await source.playbackSource(
      const Channel(id: '42', name: 'News', categoryId: '1'),
    );
    expect(playback.candidates, [
      'http://panel.example:8080/live/user/pass/42.m3u8',
      'http://panel.example:8080/live/user/pass/42.ts',
    ]);
  });
}
