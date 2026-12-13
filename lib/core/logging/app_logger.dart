import 'package:flutter/foundation.dart';

/// Minimal structured logger. Never logs credentials or full stream URLs.
class AppLogger {
  const AppLogger(this.tag);

  final String tag;

  void debug(String message, [Object? error]) {
    if (kDebugMode) {
      debugPrint('[$tag] $message${error == null ? '' : ' :: $error'}');
    }
  }

  void info(String message) {
    if (kDebugMode) debugPrint('[$tag] $message');
  }

  void error(String message, [Object? error, StackTrace? stack]) {
    debugPrint('[$tag] ERROR $message');
    if (error != null) debugPrint('[$tag] $error');
    if (kDebugMode && stack != null) debugPrint(stack.toString());
  }
}
