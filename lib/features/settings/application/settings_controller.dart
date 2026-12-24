import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/theme/app_palette.dart';
import '../domain/app_settings.dart';

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

class SettingsController extends Notifier<AppSettings> {
  static const _logger = AppLogger('settings');

  @override
  AppSettings build() {
    return AppSettings.fromJson(
      ref.watch(appPreferencesProvider).readSettings(),
    );
  }

  void update(AppSettings settings) {
    final previous = state;
    state = settings;
    ref.read(appPreferencesProvider).writeSettings(settings.toJson());
    final changes = <String>[
      if (previous.reduceMotion != settings.reduceMotion)
        'reduce motion ${settings.reduceMotion ? 'on' : 'off'}',
      if (previous.showChannelNumbers != settings.showChannelNumbers)
        'channel numbers ${settings.showChannelNumbers ? 'on' : 'off'}',
      if (previous.preferHls != settings.preferHls)
        'HLS preference ${settings.preferHls ? 'on' : 'off'}',
      if (previous.keepScreenAwake != settings.keepScreenAwake)
        'wake lock ${settings.keepScreenAwake ? 'on' : 'off'}',
      if (previous.gridDensity != settings.gridDensity)
        'grid ${settings.gridDensity.name}',
      if (previous.palette != settings.palette)
        'theme ${settings.palette.name}',
    ];
    if (changes.isNotEmpty) {
      _logger.info('Preferences updated', detail: changes.join(' · '));
    }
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
}
