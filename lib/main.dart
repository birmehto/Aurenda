import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/config/app_info.dart';
import 'core/di/providers.dart';
import 'core/logging/app_log.dart';
import 'core/logging/app_logger.dart';
import 'core/logging/log_file_sink.dart';
import 'core/utils/device_profile.dart';
import 'core/theme/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // mpv/libmpv boots once per process and then serves every platform.
  MediaKit.ensureInitialized();

  // Attach persistence before anything else can log, so startup problems are
  // captured too. The sink restores the tail of the previous session.
  await AppLog.instance.install(LogFileSink());
  const startupLogger = AppLogger('app');
  startupLogger.info(
    'Aurenda starting',
    detail: '${AppInfo.name} ${AppInfo.version} (${AppInfo.buildNumber})',
  );

  FlutterError.onError = (details) {
    const AppLogger('flutter')
        .error(details.exceptionAsString(), details.exception, details.stack);
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    const AppLogger('async').error('Uncaught asynchronous error', error, stack);
    return false;
  };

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

  final preferences = await SharedPreferences.getInstance();
  final deviceProfile = await DeviceProfile.detect().timeout(
    const Duration(seconds: 3),
    onTimeout: () => const DeviceProfile(),
  );

  startupLogger.info(
    'Startup complete',
    detail:
        '${deviceProfile.platform} · ${deviceProfile.isTelevision
            ? 'television'
            : deviceProfile.isTablet
            ? 'tablet'
            : 'phone'} layout',
  );

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        deviceProfileProvider.overrideWithValue(deviceProfile),
      ],
      child: const AurendaApp(),
    ),
  );
}
