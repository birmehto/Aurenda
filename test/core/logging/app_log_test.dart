import 'package:flutter_test/flutter_test.dart';

import 'package:aurenda/core/logging/app_log.dart';
import 'package:aurenda/core/logging/app_logger.dart';

void main() {
  group('AppLog', () {
    test('keeps the newest entries and counts evictions', () {
      final log = AppLog(maxEntries: 3);
      for (var i = 0; i < 5; i++) {
        log.append(AppLogLevel.info, 'test', 'event $i');
      }

      expect(log.count, 3);
      expect(log.entriesNewestFirst.map((entry) => entry.message), [
        'event 4',
        'event 3',
        'event 2',
      ]);
      expect(log.droppedCount, 2);
    });

    test('counts entries per level', () {
      final log = AppLog()
        ..append(AppLogLevel.info, 'test', 'one')
        ..append(AppLogLevel.warning, 'test', 'two')
        ..append(AppLogLevel.error, 'test', 'three')
        ..append(AppLogLevel.error, 'test', 'four');

      expect(log.countOf(AppLogLevel.info), 1);
      expect(log.countOf(AppLogLevel.debug), 0);
      expect(log.countOf(AppLogLevel.warning), 1);
      expect(log.countOf(AppLogLevel.error), 2);
    });

    test('ignores blank messages and trims details', () {
      final log = AppLog()
        ..append(AppLogLevel.info, 'test', '   ')
        ..append(AppLogLevel.info, 'test', ' useful ', detail: '  context  ');

      expect(log.count, 1);
      expect(log.entries.single.message, 'useful');
      expect(log.entries.single.detail, 'context');
    });

    test('exports newest first with a header and details', () {
      final log = AppLog()
        ..append(AppLogLevel.info, 'app', 'first')
        ..append(
          AppLogLevel.error,
          'player',
          'second',
          detail: 'tuning failed',
        );

      final exported = log.exportText(header: 'Diagnostics');
      expect(exported, startsWith('Diagnostics\n'));
      expect(exported.indexOf('second'), lessThan(exported.indexOf('first')));
      expect(exported, contains('tuning failed'));
      expect(exported, contains('ERROR'));
    });

    test('round-trips entries through JSON', () {
      final entry = AppLogEntry(
        time: DateTime(2026, 12, 16, 14, 3, 7, 284),
        level: AppLogLevel.warning,
        tag: 'cache',
        message: 'Catalogue cache read failed',
        detail: 'FileSystemException',
      );

      final restored = AppLogEntry.fromJson(entry.toJson());
      expect(restored, isNotNull);
      expect(restored!.time, entry.time);
      expect(restored.level, entry.level);
      expect(restored.tag, entry.tag);
      expect(restored.message, entry.message);
      expect(restored.detail, entry.detail);
      expect(restored.clock, '14:03:07.284');
    });
  });

  group('AppLogger redaction', () {
    setUp(() => AppLog.instance.clear());
    tearDown(() => AppLog.instance.clear());

    test('records levels and strips credentials, paths and tokens', () {
      const logger = AppLogger('net');
      logger.info('Request started');
      logger.error(
        'Request failed',
        'DioException: https://user:secret@example.com/live/user/pass/42.m3u8?token=abc123',
      );

      final entries = AppLog.instance.entries;
      expect(entries, hasLength(2));
      expect(entries.first.level, AppLogLevel.info);
      expect(entries.last.level, AppLogLevel.error);

      final detail = entries.last.detail;
      expect(detail, isNotNull);
      expect(detail, contains('https://example.com'));
      expect(detail, isNot(contains('secret')));
      expect(detail, isNot(contains('abc123')));
      expect(detail, isNot(contains('/live/')));
    });

    test('only records debug chatter in debug builds', () {
      const logger = AppLogger('test');
      logger.debug('draw frame');
      // flutter test runs in debug mode, so the entry is expected here.
      expect(AppLog.instance.countOf(AppLogLevel.debug), 1);
    });
  });
}
