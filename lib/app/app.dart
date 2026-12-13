import 'dart:ui' show PointerDeviceKind;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config/app_info.dart';
import '../core/di/providers.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/device_profile.dart';
import 'router.dart';

class AurendaApp extends ConsumerWidget {
  const AurendaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final profile = ref.watch(deviceProfileProvider);
    return MaterialApp.router(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      routerConfig: router,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('en'), Locale('hi'), Locale('es')],
      scrollBehavior: const _AurendaScrollBehavior(),
      builder: (context, child) {
        return DeviceProfileScope(
          profile: profile,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: AppColors.textPrimary),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
    );
  }
}

class _AurendaScrollBehavior extends MaterialScrollBehavior {
  const _AurendaScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}
