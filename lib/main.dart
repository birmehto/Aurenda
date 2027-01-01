import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kDebugMode, kIsWeb;
import 'package:flutter/semantics.dart' show SemanticsBinding;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/di/providers.dart';
import 'core/theme/app_colors.dart';
import 'core/utils/device_profile.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kDebugMode) {
    // Expose the accessibility tree in debug builds so uiautomator, Maestro,
    // and screen-reader audits can address widgets by semantic label.
    SemanticsBinding.instance.ensureSemantics();
  }
  // Cap decoded logo memory for low-RAM TV boxes browsing large playlists.
  PaintingBinding.instance.imageCache
    ..maximumSize = 400
    ..maximumSizeBytes = 80 << 20;
  // mpv/libmpv boots once per process and then serves every platform.
  MediaKit.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) => false;

  final isMobile =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  if (isMobile) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
  }

  final (preferences, deviceProfile) = await (
    SharedPreferences.getInstance(),
    DeviceProfile.detect().timeout(
      const Duration(seconds: 3),
      onTimeout: () => const DeviceProfile(),
    ),
  ).wait;

  if (isMobile) {
    // Ensure a phone always starts upright even after hot restart or process
    // death while the landscape player was open.
    await SystemChrome.setPreferredOrientations(
      deviceProfile.isTelevision
          ? const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]
          : const [DeviceOrientation.portraitUp],
    );
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        deviceProfileProvider.overrideWithValue(deviceProfile),
      ],
      child: const AirlitApp(),
    ),
  );
}
