import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config/app_info.dart';
import '../core/di/providers.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/device_profile.dart';
import '../features/ads/application/ad_providers.dart';
import '../features/settings/application/settings_controller.dart';
import '../features/settings/domain/app_settings.dart';
import 'router.dart';

class AirlitApp extends ConsumerStatefulWidget {
  const AirlitApp({super.key});

  @override
  ConsumerState<AirlitApp> createState() => _AirlitAppState();
}

class _AirlitAppState extends ConsumerState<AirlitApp>
    with WidgetsBindingObserver {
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
  void didChangeAppLifecycleState(AppLifecycleState state) {}

  @override
  void didHaveMemoryPressure() {}

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final profile = ref.watch(deviceProfileProvider);
    final (palette, appThemeMode) = ref.watch(
      settingsProvider.select(
        (settings) => (settings.palette, settings.themeMode),
      ),
    );
    final flutterThemeMode = switch (appThemeMode) {
      AppThemeMode.dark => ThemeMode.dark,
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.system => ThemeMode.system,
    };

    return MaterialApp.router(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(palette: palette),
      darkTheme: AppTheme.dark(palette: palette),
      themeMode: flutterThemeMode,
      routerConfig: router,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('en'), Locale('hi'), Locale('es')],
      scrollBehavior: const _AirlitScrollBehavior(),
      builder: (context, child) {
        final colors = context.colors;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final isMobile =
            !kIsWeb &&
            (defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS);
        final content = DeviceProfileScope(
          profile: profile,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.35,
            child: DefaultTextStyle.merge(
              style: TextStyle(color: colors.textPrimary),
              child: ColoredBox(
                color: colors.background,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        );
        if (!isMobile) return content;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
            statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: colors.surface,
            systemNavigationBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
          ),
          child: content,
        );
      },
    );
  }
}

class _AirlitScrollBehavior extends MaterialScrollBehavior {
  const _AirlitScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}
