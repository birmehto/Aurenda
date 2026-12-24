import 'app_log.dart';

/// No-op [LogSink] used on platforms without `dart:io` (such as Web).
class LogFileSink implements LogSink {
  LogFileSink({
    Object? directoryProvider,
    this.maxBytes = 512 * 1024,
    this.retainedLines = 300,
  });

  final int maxBytes;
  final int retainedLines;

  @override
  Future<void> write(AppLogEntry entry) async {}

  @override
  Future<List<AppLogEntry>> readRecent(int limit) async => const [];

  @override
  Future<void> clear() async {}
}
