import '../network/api_exception.dart';

/// Normalises a provider address: trims whitespace, adds an http scheme when
/// the user typed a bare host, and strips trailing slashes.
String normalizeServerUrl(String input) {
  var value = input.trim();
  if (value.isEmpty) return value;
  final schemeMatch = RegExp(r'^([A-Za-z][A-Za-z0-9+.-]*)://')
      .firstMatch(value);
  if (schemeMatch == null) {
    value = 'http://$value';
  } else {
    final scheme = schemeMatch.group(1)!.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      throw ApiException(
        ApiErrorKind.parse,
        'The server address must start with http:// or https://.',
      );
    }
    value = '$scheme${value.substring(schemeMatch.end - 3)}';
  }
  while (value.endsWith('/')) {
    value = value.substring(0, value.length - 1);
  }
  final uri = Uri.tryParse(value);
  if (uri == null ||
      uri.host.isEmpty ||
      RegExp(r'\s').hasMatch(value) ||
      uri.host.contains('/')) {
    throw ApiException(ApiErrorKind.parse, 'That server address is not valid.');
  }
  return value;
}

/// Stable non-cryptographic hash used for local ids and cache keys.
String stableHash(String value) {
  var hash = 0x811c9dc5;
  for (final unit in value.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}

String slugify(String value) {
  final lower = value.toLowerCase().trim();
  final buffer = StringBuffer();
  var lastDash = false;
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    final isAlphaNum = RegExp(r'[a-z0-9]').hasMatch(char);
    if (isAlphaNum) {
      buffer.write(char);
      lastDash = false;
    } else if (!lastDash && buffer.isNotEmpty) {
      buffer.write('-');
      lastDash = true;
    }
  }
  var result = buffer.toString();
  while (result.endsWith('-')) {
    result = result.substring(0, result.length - 1);
  }
  return result.isEmpty ? 'uncategorised' : result;
}
