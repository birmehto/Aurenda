import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/di/providers.dart';
import 'core/utils/device_profile.dart';
import 'core/logging/app_logger.dart';
import 'core/theme/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    const AppLogger('flutter')
        .error(details.exceptionAsString(), details.exception, details.stack);
    FlutterError.presentError(details);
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
