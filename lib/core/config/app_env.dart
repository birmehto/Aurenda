import 'package:envied/envied.dart';

part 'app_env.g.dart';

/// Build-time app configuration generated from `.env` via `envied`.
///
/// User IPTV credentials (server URL, username, password, M3U URL) are never
/// stored here — they are entered in the app and saved locally in the Android
/// Keystore via `flutter_secure_storage`.
///
/// After updating `.env`, regenerate with:
///   dart run build_runner clean && dart run build_runner build
@Envied(path: '.env', obfuscate: true)
abstract final class AppEnv {
  /// Google AdMob configuration. Only non-interruptive inline native cards
  /// are used.
  @EnviedField(varName: 'ADMOB_ENABLED', defaultValue: true, obfuscate: false)
  static const bool adsEnabled = _AppEnv.adsEnabled;

  @EnviedField(
    varName: 'ADMOB_NATIVE_ENABLED',
    defaultValue: true,
    obfuscate: false,
  )
  static const bool admobNativeEnabled = _AppEnv.admobNativeEnabled;

  @EnviedField(varName: 'ADMOB_ANDROID_NATIVE_ID', defaultValue: '')
  static final String admobAndroidNativeId = _AppEnv.admobAndroidNativeId;

  /// Optional HTTPS URL for your hosted Privacy Policy shown inside
  /// Settings -> About when provided in `.env`.
  @EnviedField(
    varName: 'PRIVACY_POLICY_URL',
    defaultValue: '',
    obfuscate: false,
  )
  static const String privacyPolicyUrl = _AppEnv.privacyPolicyUrl;
}
