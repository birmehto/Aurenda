import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show BoxFit;
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/api_exception.dart';
import '../../catalog/domain/entities/channel.dart';
import '../../catalog/domain/repositories/catalog_repository.dart';
import '../domain/playback_request.dart';

enum AspectMode { contain, cover, fill }

extension AspectModeX on AspectMode {
  String get label => switch (this) {
    AspectMode.contain => 'Fit',
    AspectMode.cover => 'Zoom',
    AspectMode.fill => 'Stretch',
  };

  BoxFit get fit => switch (this) {
    AspectMode.contain => BoxFit.contain,
    AspectMode.cover => BoxFit.cover,
    AspectMode.fill => BoxFit.fill,
  };
}

/// Owns the media_kit player for one browsing queue. mpv/libmpv underneath
/// means the same engine plays HLS, MPEG-TS and progressive streams on
/// Android, iOS, Linux, macOS, Windows and the web. The UI reads state from
/// here and never manipulates playback primitives directly.
class PlaybackController extends ChangeNotifier {
  PlaybackController({
    required this.repository,
    required PlaybackRequest request,
    required this.preferHls,
    required this.keepScreenAwake,
    required this.onChannelChanged,
    this.softwareVideo = false,
  }) : queue = List<Channel>.unmodifiable(request.queue),
       _index = request.index.clamp(0, request.queue.length - 1) {
    _bindStreams();
    _playCurrent();
  }

  static const _logger = AppLogger('player');

  final CatalogRepository repository;
  final bool preferHls;
  final bool keepScreenAwake;

  /// Emulators cannot host libmpv's hardware video output.
  final bool softwareVideo;
  final void Function(Channel channel) onChannelChanged;
  final List<Channel> queue;

  late final Player _player = Player(
    configuration: const PlayerConfiguration(
      title: 'Airlit',
      logLevel: MPVLogLevel.warn,
    ),
  );
  late final VideoController videoController = VideoController(
    _player,
    configuration: VideoControllerConfiguration(
      enableHardwareAcceleration: !softwareVideo,
      androidAttachSurfaceAfterVideoParameters: false,
    ),
  );
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  Timer? _watchdog;
  Timer? _errorCheck;
  int _generation = 0;
  int _index;
  List<String> _candidates = const [];
  int _attempt = 0;
  bool _disposed = false;
  bool _stopped = false;
  bool _errorNotified = false;
  int? _videoWidth;
  int? _videoHeight;
  bool _streamOpened = false;

  Channel get current => queue[_index];
  int get index => _index;
  bool get hasQueue => queue.length > 1;
  bool get canTryBackup => _attempt + 1 < _candidates.length;
  Player get player => _player;

  /// True once the engine has produced a frame, so the surface can fade in
  /// over the black background instead of flashing.
  bool get isVideoReady =>
      _videoHeight != null || _videoWidth != null || _player.state.playing;

  bool isLoading = true;
  bool isBuffering = false;
  bool isPlaying = false;
  bool isTryingBackup = false;
  String? errorMessage;
  String? errorDetail;
  String? resolutionLabel;
  List<AudioTrack> audioTracks = const [];
  AudioTrack? selectedAudio;
  List<SubtitleTrack> subtitleTracks = const [];
  SubtitleTrack? selectedSubtitle;
  AspectMode aspectMode = AspectMode.contain;

  double volume = 100;
  double _lastAudibleVolume = 100;
  bool isMuted = false;
  double playbackRate = 1.0;

  static const List<double> supportedRates = [0.75, 1.0, 1.25, 1.5, 2.0];

  /// True when a specific embedded subtitle track is active. `auto`/`no` are
  /// the engine's synthetic "off" placeholders.
  bool get subtitlesEnabled {
    final track = selectedSubtitle;
    return track != null && track.id != 'no' && track.id != 'auto';
  }

  Map<String, String> _headers = const {};

  Future<void> _playCurrent() async {
    final generation = ++_generation;
    playbackRate = 1.0;
    _watchdog?.cancel();
    _errorCheck?.cancel();
    _headers = const {};
    isLoading = true;
    isBuffering = true;
    isPlaying = false;
    resolutionLabel = null;
    errorMessage = null;
    errorDetail = null;
    isTryingBackup = false;
    _errorNotified = false;
    audioTracks = const [];
    selectedAudio = null;
    subtitleTracks = const [];
    selectedSubtitle = null;
    _candidates = const [];
    _attempt = 0;
    _notify();

    _logger.info(
      'Tuning channel',
      detail:
          '${current.name} · ${current.number == null ? 'no channel number' : 'channel ${current.number}'} · ${_index + 1} of ${queue.length}',
    );
    onChannelChanged(current);

    try {
      final source = await repository.playbackSource(current);
      if (generation != _generation || _disposed) return;
      var urls = source.candidates;
      if (urls.isEmpty) {
        throw ApiException(
          ApiErrorKind.parse,
          'This channel has no playable stream.',
        );
      }
      if (urls.length > 1) {
        final preferred = preferHls ? '.m3u8' : '.ts';
        final sorted = [...urls];
        sorted.sort((a, b) {
          final aw = a.toLowerCase().contains(preferred) ? 0 : 1;
          final bw = b.toLowerCase().contains(preferred) ? 0 : 1;
          return aw.compareTo(bw);
        });
        urls = sorted;
      }
      _candidates = urls;
      _headers = Map<String, String>.unmodifiable(source.headers);
      await _openUrl(urls.first, generation);
    } on ApiException catch (error) {
      _fail(error.message, generation);
    } catch (error) {
      _fail(
        'This channel could not be prepared for playback.',
        generation,
        detail: '$error',
      );
    }
  }

  Future<void> _openUrl(String url, int generation) async {
    _armWatchdog(generation);
    _errorCheck?.cancel();
    _streamOpened = false;
    try {
      await _player.open(
        Media(url, httpHeaders: _headers.isEmpty ? null : _headers),
        play: true,
      );
      if (generation != _generation || _disposed) return;
      _streamOpened = true;
      await _player.setVolume(100);
      if (keepScreenAwake) {
        unawaited(WakelockPlus.enable().catchError((Object _) {}));
      }
      _logger.info(
        'Playback started',
        detail:
            '${current.name}${resolutionLabel == null ? '' : ' · $resolutionLabel'}',
      );
    } catch (error) {
      if (generation != _generation || _disposed) return;
      _logger.warn('Stream initialisation failed', error: error);
      _handlePlaybackFailure('$error', generation);
    }
  }

  /// Keeps the controller's view of the engine in sync. media_kit reports
  /// every state through streams, so no polling is involved.
  void _bindStreams() {
    _subscriptions.addAll([
      _player.stream.playing.listen((playing) {
        if (_disposed) return;
        final changed = isPlaying != playing;
        isPlaying = playing;
        if (playing) {
          isLoading = false;
          isTryingBackup = false;
          final hadError = errorMessage != null;
          _errorCheck?.cancel();
          if (hadError && !_errorNotified) _clearError();
          _notify();
          return;
        }
        if (changed) _notify();
      }),
      _player.stream.buffering.listen((buffering) {
        if (_disposed || isBuffering == buffering) return;
        isBuffering = buffering;
        if (!buffering) isLoading = false;
        _notify();
      }),
      _player.stream.width.listen((width) {
        if (_disposed || width == null) return;
        _videoWidth = width;
        _updateResolution();
      }),
      _player.stream.height.listen((height) {
        if (_disposed || height == null) return;
        _videoHeight = height;
        _updateResolution();
      }),
      _player.stream.tracks.listen((tracks) {
        if (_disposed) return;
        audioTracks = List<AudioTrack>.unmodifiable(tracks.audio);
        subtitleTracks = List<SubtitleTrack>.unmodifiable(tracks.subtitle);
        _notify();
      }),
      _player.stream.track.listen((track) {
        if (_disposed) return;
        selectedAudio = track.audio;
        selectedSubtitle = track.subtitle;
        _notify();
      }),
      _player.stream.error.listen((message) {
        if (_disposed) return;
        _logger.warn('Player engine error', detail: message);
        _scheduleErrorConfirmation(message);
      }),
    ]);
  }

  /// A live HLS stream can report an error for one frame (segment boundary,
  /// decoder reset, a dropped packet) and go on playing. Reporting that
  /// immediately puts "Stream unavailable" over a picture that is running, so
  /// errors are confirmed a moment later, and any error already on screen is
  /// withdrawn as soon as the stream is playing again.
  void _scheduleErrorConfirmation(String detail) {
    if (_errorCheck?.isActive ?? false) return;
    final generation = _generation;
    _errorCheck?.cancel();
    _errorCheck = Timer(const Duration(milliseconds: 900), () {
      if (_disposed || generation != _generation) return;
      if (_player.state.playing || _player.state.buffering) return;
      _handlePlaybackFailure(detail, generation);
    });
  }

  void _clearError() {
    errorMessage = null;
    errorDetail = null;
    _errorNotified = false;
    isTryingBackup = false;
  }

  void _updateResolution() {
    final height = _videoHeight;
    if (height == null || height <= 0) return;
    final label = height >= 2000
        ? '4K'
        : height >= 1000
        ? '1080p'
        : height >= 700
        ? '720p'
        : '${height}p';
    if (label == resolutionLabel) return;
    resolutionLabel = label;
    _notify();
  }

  void _handlePlaybackFailure(String detail, [int? generation]) {
    if (_disposed ||
        (generation != null && generation != _generation) ||
        _errorNotified) {
      return;
    }
    // Never fail a stream that is demonstrably on screen.
    if (_player.state.playing && !_player.state.buffering) return;
    _errorNotified = true;
    errorDetail = detail;
    _logger.warn(
      'Playback interrupted',
      error: detail,
      detail: 'attempt ${_attempt + 1} of ${_candidates.length}',
    );
    if (_attempt + 1 < _candidates.length) {
      _attempt++;
      isTryingBackup = true;
      isLoading = true;
      isBuffering = true;
      _errorCheck?.cancel();
      _logger.info(
        'Trying the backup stream',
        detail: '${_attempt + 1} of ${_candidates.length}',
      );
      _notify();
      _openUrl(_candidates[_attempt], _generation);
      return;
    }
    _fail('This stream is unavailable right now.', _generation, detail: detail);
  }

  void _fail(String message, int generation, {String? detail}) {
    if (generation != _generation || _disposed) return;
    _watchdog?.cancel();
    _logger.warn('Playback failed', detail: [message, ?detail].join(' · '));
    errorMessage = message;
    errorDetail = detail;
    isLoading = false;
    isBuffering = false;
    isTryingBackup = false;
    _notify();
  }

  void _armWatchdog(int generation) {
    _watchdog?.cancel();
    _watchdog = Timer(const Duration(seconds: 20), () {
      if (_disposed || generation != _generation) return;
      if (_streamOpened && (_player.state.playing || _videoHeight != null)) {
        return;
      }
      _logger.warn('Stream timed out while tuning in');
      _handlePlaybackFailure('Stream timed out while tuning in.', generation);
    });
  }

  Future<void> togglePlayback() async {
    if (errorMessage != null || !_streamOpened) {
      await retry();
      return;
    }
    if (_player.state.playing) {
      await _player.pause();
      _logger.info('Playback paused');
    } else {
      await _player.play();
      _logger.info('Playback resumed');
    }
  }

  Future<void> next() async {
    if (!hasQueue) return;
    _index = (_index + 1) % queue.length;
    await _playCurrent();
  }

  Future<void> previous() async {
    if (!hasQueue) return;
    _index = (_index - 1 + queue.length) % queue.length;
    await _playCurrent();
  }

  Future<void> playAt(int index) async {
    if (index < 0 || index >= queue.length || index == _index) return;
    _index = index;
    await _playCurrent();
  }

  /// Jumps to a channel by provider number, used by remote-control digit entry.
  Future<void> playByNumber(int number) async {
    final target = queue.indexWhere((channel) => channel.number == number);
    if (target < 0) {
      _logger.debug('Channel number not in the current queue', '$number');
      return;
    }
    await playAt(target);
  }

  Future<void> retry() async {
    _attempt = 0;
    await _playCurrent();
  }

  Future<void> tryBackupStream() async {
    if (_attempt + 1 >= _candidates.length) return;
    _attempt++;
    _errorCheck?.cancel();
    isLoading = true;
    errorMessage = null;
    _errorNotified = false;
    _logger.info(
      'Switching to the backup stream',
      detail: '${_attempt + 1} of ${_candidates.length}',
    );
    _notify();
    await _openUrl(_candidates[_attempt], _generation);
  }

  Future<void> selectAudio(AudioTrack track) async {
    try {
      await _player.setAudioTrack(track);
      selectedAudio = track;
      _logger.info(
        'Audio track selected',
        detail: track.title ?? track.language ?? track.codec ?? 'unnamed',
      );
      _notify();
    } catch (error) {
      _logger.debug('Audio track selection failed', error);
      // Some streams expose a single fixed track; selection is best effort.
    }
  }

  Future<void> selectSubtitle(SubtitleTrack track) async {
    try {
      await _player.setSubtitleTrack(track);
      selectedSubtitle = track;
      _logger.info(
        'Subtitle track selected',
        detail: track.id == 'no' || track.id == 'auto'
            ? 'off'
            : track.title ?? track.language ?? track.codec ?? 'unnamed',
      );
      _notify();
    } catch (error) {
      _logger.debug('Subtitle track selection failed', error);
      // Embedded subtitle support varies by container and decoder.
    }
  }

  Future<void> disableSubtitles() => selectSubtitle(SubtitleTrack.no());

  void cycleAspect() {
    aspectMode =
        AspectMode.values[(aspectMode.index + 1) % AspectMode.values.length];
    _logger.info('Aspect mode changed', detail: aspectMode.label);
    _notify();
  }

  /// Sets engine output volume in the 0..100 range used by libmpv.
  Future<void> setVolume(double next) async {
    final clamped = next.clamp(0.0, 100.0);
    volume = clamped;
    if (clamped > 0) {
      _lastAudibleVolume = clamped;
      isMuted = false;
    } else {
      isMuted = true;
    }
    _notify();
    try {
      await _player.setVolume(clamped);
    } catch (error) {
      _logger.debug('Volume update failed', error);
    }
  }

  /// Toggles mute while remembering the previous audible level.
  Future<void> toggleMute() async {
    if (isMuted || volume <= 0) {
      await setVolume(_lastAudibleVolume > 0 ? _lastAudibleVolume : 100);
    } else {
      _lastAudibleVolume = volume;
      await setVolume(0);
    }
    _logger.info(isMuted ? 'Audio muted' : 'Audio unmuted');
  }

  /// Adjusts playback speed for progressive/catch-up streams.
  Future<void> setPlaybackRate(double rate) async {
    final clamped = rate.clamp(0.5, 2.0);
    playbackRate = clamped;
    _notify();
    try {
      await _player.setRate(clamped);
      _logger.info('Playback rate changed', detail: '${clamped}x');
    } catch (error) {
      _logger.debug('Playback rate update failed', error);
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Silences and tears down the player engine. Safe to call more than once and
  /// awaited by the screen before it pops, so no audio survives the exit.
  Future<void> stopPlayback() async {
    if (_stopped) return;
    _stopped = true;
    _logger.info(
      'Playback stopping',
      detail: _streamOpened ? current.name : 'no active stream',
    );
    _disposed = true;
    _generation++;
    _watchdog?.cancel();
    _errorCheck?.cancel();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    if (keepScreenAwake) {
      unawaited(WakelockPlus.disable().catchError((Object _) {}));
    }
    try {
      // Mute first so no audio survives even if the engine takes a moment.
      await _player.setVolume(0);
      await _player.pause();
    } catch (_) {
      // The engine may already be gone; disposal below still runs.
    }
    try {
      await _player.stop();
    } catch (_) {
      // Nothing left to release.
    }
    try {
      await _player.dispose();
    } catch (_) {
      // Nothing left to release.
    }
  }

  @override
  void dispose() {
    unawaited(stopPlayback());
    super.dispose();
  }
}
