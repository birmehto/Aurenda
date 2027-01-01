import 'package:meta/meta.dart';

import '../../../core/theme/app_palette.dart';

enum GridDensity { comfortable, compact }

enum AppThemeMode { dark, light, system }

/// Controls how channel directories render. `auto` uses dense scannable rows
/// on phones and visual grids on tablets, desktop, and Android TV.
enum LiveViewMode { auto, list, grid }

@immutable
class AppSettings {
  const AppSettings({
    this.reduceMotion = false,
    this.showChannelNumbers = true,
    this.preferHls = true,
    this.keepScreenAwake = true,
    this.gridDensity = GridDensity.comfortable,
    this.palette = AppPalette.coral,
    this.themeMode = AppThemeMode.dark,
    this.liveViewMode = LiveViewMode.auto,
  });

  final bool reduceMotion;
  final bool showChannelNumbers;

  /// When a provider exposes both HLS and MPEG-TS, prefer HLS.
  final bool preferHls;
  final bool keepScreenAwake;
  final GridDensity gridDensity;
  final AppPalette palette;
  final AppThemeMode themeMode;
  final LiveViewMode liveViewMode;

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    reduceMotion: json['reduceMotion'] as bool? ?? false,
    showChannelNumbers: json['showChannelNumbers'] as bool? ?? true,
    preferHls: json['preferHls'] as bool? ?? true,
    keepScreenAwake: json['keepScreenAwake'] as bool? ?? true,
    gridDensity:
        GridDensity.values.asNameMap()[json['gridDensity']] ??
        GridDensity.comfortable,
    palette: AppPalette.values.asNameMap()[json['palette']] ?? AppPalette.coral,
    themeMode:
        AppThemeMode.values.asNameMap()[json['themeMode']] ?? AppThemeMode.dark,
    liveViewMode:
        LiveViewMode.values.asNameMap()[json['liveViewMode']] ??
        LiveViewMode.auto,
  );

  Map<String, dynamic> toJson() => {
    'reduceMotion': reduceMotion,
    'showChannelNumbers': showChannelNumbers,
    'preferHls': preferHls,
    'keepScreenAwake': keepScreenAwake,
    'gridDensity': gridDensity.name,
    'palette': palette.name,
    'themeMode': themeMode.name,
    'liveViewMode': liveViewMode.name,
  };

  AppSettings copyWith({
    bool? reduceMotion,
    bool? showChannelNumbers,
    bool? preferHls,
    bool? keepScreenAwake,
    GridDensity? gridDensity,
    AppPalette? palette,
    AppThemeMode? themeMode,
    LiveViewMode? liveViewMode,
  }) => AppSettings(
    reduceMotion: reduceMotion ?? this.reduceMotion,
    showChannelNumbers: showChannelNumbers ?? this.showChannelNumbers,
    preferHls: preferHls ?? this.preferHls,
    keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
    gridDensity: gridDensity ?? this.gridDensity,
    palette: palette ?? this.palette,
    themeMode: themeMode ?? this.themeMode,
    liveViewMode: liveViewMode ?? this.liveViewMode,
  );
}
