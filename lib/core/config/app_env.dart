/// Compile-time configuration. Credentials are supplied at build time or
/// stored at runtime in the platform keystore — never in source control.
///
/// Example:
///   flutter run --dart-define=IPTV_BASE_URL=https://host:8080 \
///     --dart-define=IPTV_USERNAME=user --dart-define=IPTV_PASSWORD=pass
abstract final class AppEnv {
  static const String baseUrl = String.fromEnvironment('IPTV_BASE_URL');
  static const String username = String.fromEnvironment('IPTV_USERNAME');
  static const String password = String.fromEnvironment('IPTV_PASSWORD');
  static const String m3uUrl = String.fromEnvironment('IPTV_M3U_URL');
  static const bool forceDemo = bool.fromEnvironment('IPTV_DEMO');

  static bool get hasXtreamCredentials =>
      baseUrl.trim().isNotEmpty &&
      username.trim().isNotEmpty &&
      password.isNotEmpty;

  static bool get hasM3uPlaylist => m3uUrl.trim().isNotEmpty;

  static bool get hasCompileTimeSource =>
      hasXtreamCredentials || hasM3uPlaylist;
}
