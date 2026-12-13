import 'package:meta/meta.dart';

@immutable
class AppSettings {
  const AppSettings({
    this.reduceMotion = false,
    this.showChannelNumbers = true,
    this.preferHls = true,
    this.keepScreenAwake = true,
    this.gridDensity = GridDensity.comfortable,
  });

  final bool reduceMotion;
  final bool showChannelNumbers;

  /// When a provider exposes both HLS and MPEG-TS, prefer HLS.
  final bool preferHls;
  final bool keepScreenAwake;
  final GridDensity gridDensity;

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    reduceMotion: json['reduceMotion'] as bool? ?? false,
    showChannelNumbers: json['showChannelNumbers'] as bool? ?? true,
    preferHls: json['preferHls'] as bool? ?? true,
    keepScreenAwake: json['keepScreenAwake'] as bool? ?? true,
    gridDensity:
        GridDensity.values.asNameMap()[json['gridDensity']] ??
        GridDensity.comfortable,
  );

  Map<String, dynamic> toJson() => {
    'reduceMotion': reduceMotion,
    'showChannelNumbers': showChannelNumbers,
    'preferHls': preferHls,
    'keepScreenAwake': keepScreenAwake,
    'gridDensity': gridDensity.name,
  };

  AppSettings copyWith({
    bool? reduceMotion,
    bool? showChannelNumbers,
    bool? preferHls,
    bool? keepScreenAwake,
    GridDensity? gridDensity,
  }) => AppSettings(
    reduceMotion: reduceMotion ?? this.reduceMotion,
    showChannelNumbers: showChannelNumbers ?? this.showChannelNumbers,
    preferHls: preferHls ?? this.preferHls,
    keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
    gridDensity: gridDensity ?? this.gridDensity,
  );
}

enum GridDensity { comfortable, compact }
