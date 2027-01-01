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

  /// Google AdMob configuration. When an ad unit ID is left empty the app
  /// falls back to Google's sample test unit for that platform, so debug and
  /// review builds never serve live ads by accident.
  static const bool adsEnabled = bool.fromEnvironment(
    'ADMOB_ENABLED',
    defaultValue: true,
  );

  /// Non-interruptive defaults: banners and inline native sponsored cards are
  /// enabled while browsing; full-screen interstitials stay disabled so
  /// channel tuning and playback are never interrupted.
  static const bool admobBannerEnabled = bool.fromEnvironment(
    'ADMOB_BANNER_ENABLED',
    defaultValue: true,
  );
  static const bool admobNativeEnabled = bool.fromEnvironment(
    'ADMOB_NATIVE_ENABLED',
    defaultValue: true,
  );
  static const bool admobInterstitialsEnabled = bool.fromEnvironment(
    'ADMOB_INTERSTITIALS_ENABLED',
    defaultValue: false,
  );
  static const String admobAndroidBannerId = String.fromEnvironment(
    'ADMOB_ANDROID_BANNER_ID',
  );
  static const String admobAndroidNativeId = String.fromEnvironment(
    'ADMOB_ANDROID_NATIVE_ID',
  );
  static const String admobAndroidInterstitialId = String.fromEnvironment(
    'ADMOB_ANDROID_INTERSTITIAL_ID',
  );
  static const String admobIosBannerId = String.fromEnvironment(
    'ADMOB_IOS_BANNER_ID',
  );
  static const String admobIosNativeId = String.fromEnvironment(
    'ADMOB_IOS_NATIVE_ID',
  );
  static const String admobIosInterstitialId = String.fromEnvironment(
    'ADMOB_IOS_INTERSTITIAL_ID',
  );

  static bool get hasXtreamCredentials =>
      baseUrl.trim().isNotEmpty &&
      username.trim().isNotEmpty &&
      password.isNotEmpty;

  static bool get hasM3uPlaylist => m3uUrl.trim().isNotEmpty;

  static bool get hasCompileTimeSource =>
      hasXtreamCredentials || hasM3uPlaylist;
}
