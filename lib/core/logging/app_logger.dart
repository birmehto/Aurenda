import 'package:flutter/foundation.dart';

import 'app_log.dart';

/// Minimal structured logger shared by every layer.
///
/// Console output is limited to debug builds, while entries also flow into
/// [AppLog] so the in-app diagnostics viewer can show what happened. Messages
/// are authored by the app; error details are sanitised so full stream URLs
/// and provider credentials never reach the log.
class AppLogger {
  const AppLogger(this.tag);

  final String tag;

  void debug(String message, [Object? error]) {
    final detail = _sanitize(error);
    if (kDebugMode) {
      debugPrint('[$tag] $message${detail == null ? '' : ' :: $detail'}');
      AppLog.instance.append(AppLogLevel.debug, tag, message, detail: detail);
    }
  }

  void info(String message, {String? detail}) {
    if (kDebugMode) {
      debugPrint('[$tag] $message${detail == null ? '' : ' :: $detail'}');
    }
    AppLog.instance.append(AppLogLevel.info, tag, message, detail: detail);
  }

  void warn(String message, {Object? error, String? detail}) {
    final detailText = [
      if (error != null) _sanitize(error),
      detail,
    ].whereType<String>().join(' · ');
    debugPrint(
      '[$tag] WARN $message${detailText.isEmpty ? '' : ' :: $detailText'}',
    );
    AppLog.instance.append(
      AppLogLevel.warning,
      tag,
      message,
      detail: detailText.isEmpty ? null : detailText,
    );
  }

  void error(String message, [Object? error, StackTrace? stack]) {
    final detailText = _sanitize(error);
    debugPrint(
      '[$tag] ERROR $message${detailText == null ? '' : ' :: $detailText'}',
    );
    final stackText = stack == null
        ? null
        : _sanitize(stack.toString().split('\n').take(6).join('\n'));
    AppLog.instance.append(
      AppLogLevel.error,
      tag,
      message,
      detail: [?detailText, ?stackText].join('\n'),
    );
  }

  /// Redacts every URL down to its origin, keeping the host useful for
  /// diagnosis while dropping paths, credentials and query tokens.
  static String? _sanitize(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    if (text.isEmpty) return null;
    final redacted = text.replaceAllMapped(RegExp(r'https?://\S+'), (match) {
      final uri = Uri.tryParse(match.group(0)!);
      if (uri == null || uri.host.isEmpty) return '[redacted url]';
      return '${uri.scheme}://${uri.host}';
    });
    return redacted.length > 1400
        ? '${redacted.substring(0, 1400)}…'
        : redacted;
  }
}
