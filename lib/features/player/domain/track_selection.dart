import 'package:media_kit/media_kit.dart';

/// Pure helpers for the audio/subtitle picker. Keeping the filtering and
/// labelling outside the widget makes the track rules easy to test.
bool isSyntheticTrackId(String id) => id == 'auto' || id == 'no';

/// `auto` and `no` are media_kit placeholders, not real streams.
List<AudioTrack> selectableAudioTracks(Iterable<AudioTrack> tracks) => tracks
    .where((track) => !isSyntheticTrackId(track.id))
    .toList(growable: false);

/// Embedded subtitle tracks only; external URI/data tracks are not exposed
/// by this screen and the synthetic placeholders are handled by "Off".
List<SubtitleTrack> selectableSubtitleTracks(Iterable<SubtitleTrack> tracks) =>
    tracks
        .where(
          (track) => !isSyntheticTrackId(track.id) && !track.uri && !track.data,
        )
        .toList(growable: false);

/// Whether the "Off" row should be marked selected.
bool subtitlesAreOff(SubtitleTrack? selected) =>
    selected == null || isSyntheticTrackId(selected.id);

String trackLabel({
  String? language,
  String? title,
  String? codec,
  String fallback = 'Default track',
}) {
  final parts = <String>[
    if (language != null && language.isNotEmpty && language != 'und')
      language.toUpperCase(),
    if (title != null && title.isNotEmpty) title,
    if (codec != null && codec.isNotEmpty) codec.toUpperCase(),
  ];
  return parts.isEmpty ? fallback : parts.join('  •  ');
}
