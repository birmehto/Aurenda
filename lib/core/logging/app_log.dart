import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Severity of an [AppLogEntry], ordered from chatter to failure.
enum AppLogLevel {
  debug,
  info,
  warning,
  error;

  String get label => switch (this) {
    debug => 'DEBUG',
    info => 'INFO',
    warning => 'WARN',
    error => 'ERROR',
  };

  /// Plural noun used by the log viewer filters.
  String get filterLabel => switch (this) {
    debug => 'Debug',
    info => 'Info',
    warning => 'Warnings',
    error => 'Errors',
  };
}

/// One immutable diagnostic event. Entries never contain credentials: the
/// logger redacts URLs before they reach this model.
@immutable
class AppLogEntry {
  const AppLogEntry({
    required this.time,
    required this.level,
    required this.tag,
    required this.message,
    this.detail,
  });

  final DateTime time;
  final AppLogLevel level;
  final String tag;
  final String message;
  final String? detail;

  /// Local wall-clock time, e.g. `14:03:07.284`.
  String get clock {
    final local = time.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    final millis = local.millisecond.toString().padLeft(3, '0');
    return '${two(local.hour)}:${two(local.minute)}:${two(local.second)}.$millis';
  }

  /// Human-readable single line used by copy/export.
  String toLine() {
    final buffer = StringBuffer()
      ..write(time.toIso8601String())
      ..write('  ')
      ..write(level.label.padRight(5))
      ..write('  [')
      ..write(tag)
      ..write('] ')
      ..write(message);
    final extra = detail;
    if (extra != null && extra.isNotEmpty) {
      buffer
        ..write('\n    ')
        ..write(extra.replaceAll('\n', '\n    '));
    }
    return buffer.toString();
  }

  Map<String, dynamic> toJson() => {
    'time': time.toUtc().toIso8601String(),
    'level': level.name,
    'tag': tag,
    'message': message,
    if (detail != null && detail!.isNotEmpty) 'detail': detail,
  };

  static AppLogEntry? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final time = DateTime.tryParse(raw['time']?.toString() ?? '');
    final message = raw['message']?.toString() ?? '';
    if (time == null || message.isEmpty) return null;
    final level =
        AppLogLevel.values.asNameMap()[raw['level']] ?? AppLogLevel.info;
    return AppLogEntry(
      time: time.toLocal(),
      level: level,
      tag: raw['tag']?.toString() ?? 'app',
      message: message,
      detail: raw['detail']?.toString(),
    );
  }
}

/// Destination for persisted entries. Implemented by `LogFileSink`; the
/// interface keeps the in-memory log testable and free of platform channels.
abstract interface class LogSink {
  Future<void> write(AppLogEntry entry);
  Future<List<AppLogEntry>> readRecent(int limit);
  Future<void> clear();
}

/// The in-app diagnostics buffer.
///
/// A bounded ring buffer of recent events, newest last, mirrored to a [LogSink]
/// when one is installed. Every surface that writes through `AppLogger` lands
/// here, so the Settings log viewer shows the same trail that reaches the
/// console without retaining an unbounded history.
class AppLog extends ChangeNotifier {
  AppLog({this.maxEntries = 400});

  /// Process-wide instance used by `AppLogger`. The viewer and providers read
  /// from here; tests can create an isolated instance.
  static final AppLog instance = AppLog();

  final int maxEntries;

  final List<AppLogEntry> _entries = [];
  LogSink? _sink;
  int _dropped = 0;
  bool _notifyScheduled = false;

  /// Defers notifications while the framework is inside build/layout/paint so
  /// logging during a build never triggers `markNeedsBuild()` on listeners
  /// such as the Settings log badge or Diagnostics viewer.
  void _scheduleNotify() {
    SchedulerBinding? binding;
    try {
      binding = SchedulerBinding.instance;
    } catch (_) {
      notifyListeners();
      return;
    }
    if (binding.schedulerPhase != SchedulerPhase.persistentCallbacks) {
      notifyListeners();
      return;
    }
    if (_notifyScheduled) return;
    _notifyScheduled = true;
    binding.addPostFrameCallback((_) {
      _notifyScheduled = false;
      notifyListeners();
    });
  }

  List<AppLogEntry> get entries => List<AppLogEntry>.unmodifiable(_entries);

  /// Newest first, which is the order the viewer renders.
  List<AppLogEntry> get entriesNewestFirst =>
      _entries.reversed.toList(growable: false);

  int get count => _entries.length;

  /// Entries evicted since the buffer was last cleared.
  int get droppedCount => _dropped;

  int countOf(AppLogLevel level) =>
      _entries.where((entry) => entry.level == level).length;

  bool get isEmpty => _entries.isEmpty;

  /// Attaches a persistent sink and restores the tail of the previous run,
  /// oldest first, ahead of anything logged during this one.
  Future<void> install(LogSink sink) async {
    _sink = sink;
    try {
      final restored = await sink.readRecent(maxEntries);
      if (restored.isNotEmpty) {
        _entries.insertAll(0, restored);
        _trim();
        _scheduleNotify();
      }
    } catch (error) {
      debugPrint('[log] unable to restore previous entries :: $error');
    }
  }

  void append(AppLogLevel level, String tag, String message, {String? detail}) {
    final trimmedMessage = message.trim();
    if (trimmedMessage.isEmpty) return;
    final cleanDetail = detail?.trim();
    final entry = AppLogEntry(
      time: DateTime.now(),
      level: level,
      tag: tag,
      message: _truncate(trimmedMessage, 400),
      detail: cleanDetail == null || cleanDetail.isEmpty
          ? null
          : _truncate(cleanDetail, 1400),
    );
    _entries.add(entry);
    _trim();
    unawaited(_sink?.write(entry) ?? Future<void>.value());
    _scheduleNotify();
  }

  /// Wipes the buffer and the persisted file.
  void clear() {
    _entries.clear();
    _dropped = 0;
    final sink = _sink;
    if (sink != null) unawaited(sink.clear());
    _scheduleNotify();
  }

  /// Formats entries for the clipboard. Defaults to the whole buffer, newest
  /// first, under an optional header supplied by the caller.
  String exportText({Iterable<AppLogEntry>? entries, String? header}) {
    final source = entries ?? entriesNewestFirst;
    final buffer = StringBuffer();
    if (header != null && header.isNotEmpty) {
      final rule = List.filled(header.length.clamp(1, 48), '─').join();
      buffer
        ..writeln(header)
        ..writeln(rule)
        ..writeln();
    }
    if (source.isEmpty) {
      buffer.writeln('No entries recorded.');
    } else {
      for (final entry in source) {
        buffer
          ..writeln(entry.toLine())
          ..writeln();
      }
    }
    return buffer.toString().trimRight();
  }

  void _trim() {
    final overflow = _entries.length - maxEntries;
    if (overflow <= 0) return;
    _entries.removeRange(0, overflow);
    _dropped += overflow;
  }

  static String _truncate(String value, int max) =>
      value.length <= max ? value : '${value.substring(0, max)}…';
}
