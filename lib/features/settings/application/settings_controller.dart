import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/app_palette.dart';
import '../domain/app_settings.dart';

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    return AppSettings.fromJson(
      ref.watch(appPreferencesProvider).readSettings(),
    );
  }

  void update(AppSettings settings) {
    state = settings;
    ref.read(appPreferencesProvider).writeSettings(settings.toJson());
  }

  void setReduceMotion(bool value) =>
      update(state.copyWith(reduceMotion: value));
  void setShowChannelNumbers(bool value) =>
      update(state.copyWith(showChannelNumbers: value));
  void setPreferHls(bool value) => update(state.copyWith(preferHls: value));
  void setKeepScreenAwake(bool value) =>
      update(state.copyWith(keepScreenAwake: value));
  void setGridDensity(GridDensity density) =>
      update(state.copyWith(gridDensity: density));
  void setPalette(AppPalette palette) =>
      update(state.copyWith(palette: palette));
  void setThemeMode(AppThemeMode mode) =>
      update(state.copyWith(themeMode: mode));
  void setLiveViewMode(LiveViewMode mode) =>
      update(state.copyWith(liveViewMode: mode));
}
