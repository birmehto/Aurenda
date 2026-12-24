import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'app_log.dart';

/// Appends structured log entries to a JSONL file in the app's support
/// directory. Writes are serialised so concurrent log calls cannot interleave,
/// and every failure is swallowed: diagnostics must never take the app down.
///
/// The file is trimmed back to a small tail when it grows past [maxBytes], so
/// long sessions cannot fill the device.
class LogFileSink implements LogSink {
  LogFileSink({
    Future<Directory> Function()? directoryProvider,
    this.maxBytes = 512 * 1024,
    this.retainedLines = 300,
  }) : _directoryProvider = directoryProvider ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _directoryProvider;
  final int maxBytes;
  final int retainedLines;

  Future<File>? _file;
  Future<void> _queue = Future<void>.value();

  Future<File> _resolve() => _file ??= () async {
    final base = await _directoryProvider();
    final directory = Directory('${base.path}/logs');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return File('${directory.path}/aurenda.log');
  }();

  @override
  Future<void> write(AppLogEntry entry) {
    final line = '${jsonEncode(entry.toJson())}\n';
    return _queue = _queue.then((_) async {
      try {
        final file = await _resolve();
        await file.writeAsString(line, mode: FileMode.append);
        if (await file.length() > maxBytes) {
          final tail = await file.readAsLines();
          final keep = tail.length > retainedLines
              ? tail.sublist(tail.length - retainedLines)
              : tail;
          await file.writeAsString('${keep.join('\n')}\n', flush: true);
        }
      } catch (error) {
        // Deliberately not routed through AppLogger: a failing log sink must
        // not recursively generate more log traffic.
        debugPrint('[log] unable to persist entry :: $error');
      }
    });
  }

  @override
  Future<List<AppLogEntry>> readRecent(int limit) async {
    try {
      final file = await _resolve();
      if (!await file.exists()) return const [];
      final lines = await file.readAsLines();
      final entries = <AppLogEntry>[];
      for (final line in lines.reversed) {
        if (entries.length >= limit) break;
        if (line.trim().isEmpty) continue;
        try {
          final entry = AppLogEntry.fromJson(jsonDecode(line));
          if (entry != null) entries.add(entry);
        } catch (_) {
          // Skip malformed lines rather than abandoning the whole history.
        }
      }
      return entries.reversed.toList(growable: false);
    } catch (error) {
      debugPrint('[log] unable to read persisted log :: $error');
      return const [];
    }
  }

  @override
  Future<void> clear() async {
    try {
      final file = await _resolve();
      if (await file.exists()) await file.delete();
    } catch (error) {
      debugPrint('[log] unable to clear persisted log :: $error');
    }
  }
}
