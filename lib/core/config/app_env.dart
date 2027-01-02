import 'package:envied/envied.dart';

part 'app_env.g.dart';

/// Build-time configuration generated from `.env` via `envied`.
///
/// Secrets are XOR-obfuscated at codegen time and `.env` / `app_env.g.dart`
/// are gitignored so credentials never land in source control.
///
/// After updating `.env`, regenerate with:
///   dart run build_runner build --delete-conflicting-outputs
@Envied(path: '.env', obfuscate: true)
abstract final class AppEnv {
  @EnviedField(varName: 'IPTV_BASE_URL', defaultValue: '')
  static final String baseUrl = _AppEnv.baseUrl;

  @EnviedField(varName: 'IPTV_USERNAME', defaultValue: '')
  static final String username = _AppEnv.username;

  @EnviedField(varName: 'IPTV_PASSWORD', defaultValue: '')
  static final String password = _AppEnv.password;

  @EnviedField(varName: 'IPTV_M3U_URL', defaultValue: '')
  static final String m3uUrl = _AppEnv.m3uUrl;

  @EnviedField(varName: 'IPTV_DEMO', defaultValue: false, obfuscate: false)
  static const bool forceDemo = _AppEnv.forceDemo;

  /// Google AdMob configuration. When an ad unit ID is left empty the app
  /// falls back to Google's sample test unit for that platform, so debug and
  /// review builds never serve live ads by accident.
  @EnviedField(varName: 'ADMOB_ENABLED', defaultValue: true, obfuscate: false)
  static const bool adsEnabled = _AppEnv.adsEnabled;

  /// Non-interruptive defaults: inline native sponsored cards are enabled
  /// while browsing; sticky banners and full-screen interstitials stay
  /// disabled so navigation and playback are never interrupted and
  /// `AdConfig.usesTestUnits` accurately reflects the active native unit ID.
  @EnviedField(
    varName: 'ADMOB_BANNER_ENABLED',
    defaultValue: false,
    obfuscate: false,
  )
  static const bool admobBannerEnabled = _AppEnv.admobBannerEnabled;

  @EnviedField(
    varName: 'ADMOB_NATIVE_ENABLED',
    defaultValue: true,
    obfuscate: false,
  )
  static const bool admobNativeEnabled = _AppEnv.admobNativeEnabled;

  @EnviedField(
    varName: 'ADMOB_INTERSTITIALS_ENABLED',
    defaultValue: false,
    obfuscate: false,
  )
  static const bool admobInterstitialsEnabled =
      _AppEnv.admobInterstitialsEnabled;

  @EnviedField(varName: 'ADMOB_ANDROID_BANNER_ID', defaultValue: '')
  static final String admobAndroidBannerId = _AppEnv.admobAndroidBannerId;

  @EnviedField(varName: 'ADMOB_ANDROID_NATIVE_ID', defaultValue: '')
  static final String admobAndroidNativeId = _AppEnv.admobAndroidNativeId;

  @EnviedField(varName: 'ADMOB_ANDROID_INTERSTITIAL_ID', defaultValue: '')
  static final String admobAndroidInterstitialId =
      _AppEnv.admobAndroidInterstitialId;

  @EnviedField(varName: 'ADMOB_IOS_BANNER_ID', defaultValue: '')
  static final String admobIosBannerId = _AppEnv.admobIosBannerId;

  @EnviedField(varName: 'ADMOB_IOS_NATIVE_ID', defaultValue: '')
  static final String admobIosNativeId = _AppEnv.admobIosNativeId;

  @EnviedField(varName: 'ADMOB_IOS_INTERSTITIAL_ID', defaultValue: '')
  static final String admobIosInterstitialId = _AppEnv.admobIosInterstitialId;

  /// Optional HTTPS URL for your hosted Privacy Policy shown inside
  /// Settings -> About when provided in `.env`.
  @EnviedField(
    varName: 'PRIVACY_POLICY_URL',
    defaultValue: '',
    obfuscate: false,
  )
  static const String privacyPolicyUrl = _AppEnv.privacyPolicyUrl;

  /// Controls whether the Connect screen exposes the community `iptv-org`
  /// public playlist shortcut. Set `ENABLE_PUBLIC_PLAYLISTS=false` in `.env`
  /// for strict bring-your-own-playlist Play Store releases.
  @EnviedField(
    varName: 'ENABLE_PUBLIC_PLAYLISTS',
    defaultValue: true,
    obfuscate: false,
  )
  static const bool enablePublicPlaylists = _AppEnv.enablePublicPlaylists;

  static bool get hasXtreamCredentials =>
      baseUrl.trim().isNotEmpty &&
      username.trim().isNotEmpty &&
      password.isNotEmpty;

  static bool get hasM3uPlaylist => m3uUrl.trim().isNotEmpty;

  static bool get hasCompileTimeSource =>
      hasXtreamCredentials || hasM3uPlaylist;
}
