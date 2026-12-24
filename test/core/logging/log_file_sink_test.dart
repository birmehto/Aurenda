import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:aurenda/core/logging/app_log.dart';
import 'package:aurenda/core/logging/log_file_sink.dart';

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('aurenda-log-test');
  });

  tearDown(() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  AppLogEntry entry(int index, {AppLogLevel level = AppLogLevel.info}) =>
      AppLogEntry(
        time: DateTime.utc(2026, 12, 16, 12, 0, index),
        level: level,
        tag: 'test',
        message: 'event $index',
      );

  LogFileSink sink() => LogFileSink(directoryProvider: () async => directory);

  test('persists entries and restores the newest tail in order', () async {
    final log = sink();
    for (var i = 0; i < 5; i++) {
      await log.write(entry(i));
    }

    final restored = await log.readRecent(3);
    expect(restored, hasLength(3));
    expect(restored.map((item) => item.message), [
      'event 2',
      'event 3',
      'event 4',
    ]);
  });

  test('clears the persisted file', () async {
    final log = sink();
    await log.write(entry(1));
    expect(await log.readRecent(10), hasLength(1));

    await log.clear();
    expect(await log.readRecent(10), isEmpty);
  });

  test('ignores malformed lines instead of failing', () async {
    final file = File('${directory.path}/logs/aurenda.log');
    await file.parent.create(recursive: true);
    await file.writeAsString('not json\n{"broken":true}\n');

    final restored = await sink().readRecent(10);
    expect(restored, isEmpty);
  });
}
