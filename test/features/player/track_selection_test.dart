import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';

import 'package:aurenda/features/player/domain/track_selection.dart';

void main() {
  test('selectableAudioTracks drops synthetic placeholders', () {
    const auto = AudioTrack('auto', null, null);
    const none = AudioTrack('no', null, null);
    const english = AudioTrack('1', 'English', 'en', codec: 'aac');

    expect(selectableAudioTracks([auto, none, english]), [english]);
  });

  test('selectableSubtitleTracks keeps embedded tracks only', () {
    const auto = SubtitleTrack('auto', null, null);
    const none = SubtitleTrack('no', null, null);
    const embedded = SubtitleTrack('2', null, 'en', codec: 'subrip');
    final external = SubtitleTrack.uri('https://example.com/en.vtt');

    expect(selectableSubtitleTracks([auto, none, embedded, external]), [
      embedded,
    ]);
  });

  test('subtitlesAreOff recognises null, auto and no', () {
    expect(subtitlesAreOff(null), isTrue);
    expect(subtitlesAreOff(const SubtitleTrack('auto', null, null)), isTrue);
    expect(subtitlesAreOff(const SubtitleTrack('no', null, null)), isTrue);
    expect(subtitlesAreOff(const SubtitleTrack('3', 'English', 'en')), isFalse);
  });

  test('trackLabel formats language, title and codec with a fallback', () {
    expect(
      trackLabel(language: 'en', title: 'Commentary', codec: 'aac'),
      'EN  •  Commentary  •  AAC',
    );
    expect(trackLabel(language: 'und'), 'Default track');
    expect(trackLabel(fallback: 'Track 2'), 'Track 2');
  });
}
