import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aurenda/core/network/api_exception.dart';
import 'package:aurenda/core/network/dio_factory.dart';
import 'package:aurenda/features/catalog/data/repositories/remote_catalog_repository.dart';
import 'package:aurenda/features/catalog/data/sources/m3u_source.dart';
import 'package:aurenda/features/catalog/domain/entities/catalog.dart';
import 'package:aurenda/features/catalog/domain/entities/iptv_credentials.dart';

import '../../support/fake_http_adapter.dart';

const _credentials = IptvCredentials(
  kind: ProviderKind.m3u,
  m3uUrl: 'https://playlist.example/list.m3u',
);

String _playlist(String channelName) =>
    '#EXTM3U\n'
    '#EXTINF:-1 group-title="News",$channelName\n'
    'https://stream.example/$channelName.m3u8\n';

void main() {
  test('force refresh bypasses the M3U in-memory playlist cache', () async {
    var calls = 0;
    final adapter = FakeHttpAdapter((_) {
      calls++;
      return (status: 200, body: _playlist(calls == 1 ? 'First' : 'Second'));
    });
    final dio = Dio()..httpClientAdapter = adapter;
    final repository = RemoteCatalogRepository(
      source: M3uSource(credentials: _credentials, dio: dio),
    );

    final initial = await repository.load();
    expect(initial.channels.single.name, 'First');
    expect(adapter.requests, hasLength(1));

    final refreshed = await repository.load(forceRefresh: true);
    expect(refreshed.channels.single.name, 'Second');
    expect(adapter.requests, hasLength(2));
  });

  test(
    'concurrent category and channel reads share one playlist fetch',
    () async {
      final adapter = FakeHttpAdapter(
        (_) => (status: 200, body: _playlist('Shared')),
      );
      final dio = Dio()..httpClientAdapter = adapter;
      final source = M3uSource(credentials: _credentials, dio: dio);

      final results = await Future.wait<Object>([
        source.fetchCategories(),
        source.fetchChannels(),
      ]);

      expect(adapter.requests, hasLength(1));
      expect(results[0], isA<List>());
      expect(results[1], isA<List>());
    },
  );

  test('an HTTP 401 from an M3U link surfaces as an auth error', () async {
    final adapter = FakeHttpAdapter((_) => (status: 401, body: 'Unauthorized'));
    final dio = DioFactory.create()..httpClientAdapter = adapter;
    final source = M3uSource(credentials: _credentials, dio: dio);

    await expectLater(
      source.authenticate(),
      throwsA(
        isA<ApiException>()
            .having((error) => error.kind, 'kind', ApiErrorKind.auth)
            .having((error) => error.statusCode, 'status', 401),
      ),
    );
  });
}
