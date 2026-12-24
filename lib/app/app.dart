import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config/app_info.dart';
import '../core/di/providers.dart';
import '../core/logging/app_logger.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/device_profile.dart';
import '../features/ads/application/ad_providers.dart';
import '../features/settings/application/settings_controller.dart';
import 'router.dart';

class AurendaApp extends ConsumerStatefulWidget {
  const AurendaApp({super.key});

  @override
  ConsumerState<AurendaApp> createState() => _AurendaAppState();
}

class _AurendaAppState extends ConsumerState<AurendaApp>
    with WidgetsBindingObserver {
  static const _logger = AppLogger('lifecycle');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!ref.read(adsSupportedProvider)) return;
      unawaited(ref.read(adServiceProvider).initialize());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _logger.debug('Lifecycle ${state.name}');
  }

  @override
  void didHaveMemoryPressure() {
    _logger.warn('The platform reported memory pressure');
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final profile = ref.watch(deviceProfileProvider);
    final palette = ref.watch(
      settingsProvider.select((settings) => settings.palette),
    );
    return MaterialApp.router(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      color: AppColors.background,
      theme: AppTheme.dark(palette: palette),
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
              child: ColoredBox(
                color: AppColors.background,
                child: child ?? const SizedBox.shrink(),
              ),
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
