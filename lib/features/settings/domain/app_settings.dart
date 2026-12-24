import 'package:meta/meta.dart';

import '../../../core/theme/app_palette.dart';

@immutable
class AppSettings {
  const AppSettings({
    this.reduceMotion = false,
    this.showChannelNumbers = true,
    this.preferHls = true,
    this.keepScreenAwake = true,
    this.gridDensity = GridDensity.comfortable,
    this.palette = AppPalette.azure,
  });

  final bool reduceMotion;
  final bool showChannelNumbers;

  /// When a provider exposes both HLS and MPEG-TS, prefer HLS.
  final bool preferHls;
  final bool keepScreenAwake;
  final GridDensity gridDensity;
  final AppPalette palette;

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    reduceMotion: json['reduceMotion'] as bool? ?? false,
    showChannelNumbers: json['showChannelNumbers'] as bool? ?? true,
    preferHls: json['preferHls'] as bool? ?? true,
    keepScreenAwake: json['keepScreenAwake'] as bool? ?? true,
    gridDensity:
        GridDensity.values.asNameMap()[json['gridDensity']] ??
        GridDensity.comfortable,
    palette:
        AppPalette.values.asNameMap()[json['palette']] ?? AppPalette.azure,
  );

  Map<String, dynamic> toJson() => {
    'reduceMotion': reduceMotion,
    'showChannelNumbers': showChannelNumbers,
    'preferHls': preferHls,
    'keepScreenAwake': keepScreenAwake,
    'gridDensity': gridDensity.name,
    'palette': palette.name,
  };

  AppSettings copyWith({
    bool? reduceMotion,
    bool? showChannelNumbers,
    bool? preferHls,
    bool? keepScreenAwake,
    GridDensity? gridDensity,
    AppPalette? palette,
  }) => AppSettings(
    reduceMotion: reduceMotion ?? this.reduceMotion,
    showChannelNumbers: showChannelNumbers ?? this.showChannelNumbers,
    preferHls: preferHls ?? this.preferHls,
    keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
    gridDensity: gridDensity ?? this.gridDensity,
    palette: palette ?? this.palette,
  );
}

enum GridDensity { comfortable, compact }
