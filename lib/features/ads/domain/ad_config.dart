import 'package:flutter/foundation.dart';

import '../../../core/config/app_env.dart';

/// Resolves the production Android AdMob Native Advanced unit ID strictly from
/// `.env` (`envied`). No Google sample test unit IDs are bundled.
@immutable
class AdConfig {
  const AdConfig({
    this.enabled = AppEnv.adsEnabled,
    this.nativeEnabled = AppEnv.admobNativeEnabled,
    this.androidNativeId = '',
  });

  static final AdConfig fromEnvironment = AdConfig(
    enabled: AppEnv.adsEnabled,
    nativeEnabled: AppEnv.admobNativeEnabled,
    androidNativeId: AppEnv.admobAndroidNativeId,
  );

  final bool enabled;
  final bool nativeEnabled;
  final String androidNativeId;

  bool get isSupportedPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get hasNativeUnitId => androidNativeId.trim().isNotEmpty;

  String nativeUnitId(TargetPlatform platform) => androidNativeId.trim();
}
