import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show BoxFit;
import 'package:video_player/video_player.dart';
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

/// Owns the ExoPlayer-backed controller for one browsing queue. The UI reads
/// state from here and never manipulates playback primitives directly.
class PlaybackController extends ChangeNotifier {
  PlaybackController({
    required this.repository,
    required PlaybackRequest request,
    required this.preferHls,
    required this.keepScreenAwake,
    required this.onChannelChanged,
  }) : queue = List<Channel>.unmodifiable(request.queue),
       _index = request.index.clamp(0, request.queue.length - 1) {
    _playCurrent();
  }

  static const _logger = AppLogger('player');

  final CatalogRepository repository;
  final bool preferHls;
  final bool keepScreenAwake;
  final void Function(Channel channel) onChannelChanged;
  final List<Channel> queue;

  VideoPlayerController? _video;
  VideoPlayerController? _previousVideo;
  Timer? _watchdog;
  Timer? _errorCheck;
  int _generation = 0;
  int _index;
  List<String> _candidates = const [];
  int _attempt = 0;
  bool _disposed = false;
  bool _stopped = false;
  bool _errorNotified = false;

  Channel get current => queue[_index];
  int get index => _index;
  bool get hasQueue => queue.length > 1;
  bool get canTryBackup => _attempt + 1 < _candidates.length;
  VideoPlayerController? get videoController => _video;

  bool isLoading = true;
  bool isBuffering = false;
  bool isPlaying = false;
  bool isTryingBackup = false;
  String? errorMessage;
  String? errorDetail;
  String? resolutionLabel;
  List<VideoAudioTrack> audioTracks = const [];
  VideoAudioTrack? selectedAudio;
  AspectMode aspectMode = AspectMode.contain;

  Future<void> _playCurrent() async {
    final generation = ++_generation;
    _watchdog?.cancel();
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
      await _openUrl(urls.first, generation, headers: source.headers);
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

  Future<void> _openUrl(
    String url,
    int generation, {
    Map<String, String> headers = const {},
  }) async {
    _armWatchdog(generation);
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(url),
      httpHeaders: headers,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: false),
    );
    try {
      await controller.initialize();
      if (generation != _generation || _disposed) {
        await controller.dispose();
        return;
      }
      _detachCurrent();
      _video = controller;
      _previousVideo?.dispose();
      _previousVideo = null;
      controller.addListener(_handleValue);
      await controller.setVolume(1);
      await controller.play();
      _watchdog?.cancel();
      isLoading = false;
      isBuffering = false;
      _updateResolution(controller);
      unawaited(_loadAudioTracks(controller));
      if (keepScreenAwake) unawaited(WakelockPlus.enable());
      _logger.info(
        'Playback started',
        detail:
            '${current.name}${resolutionLabel == null ? '' : ' · $resolutionLabel'}',
      );
      _notify();
    } catch (error) {
      _logger.warn('Stream initialisation failed', error: error);
      await controller.dispose();
      _handlePlaybackFailure('$error');
    }
  }

  Future<void> _loadAudioTracks(VideoPlayerController controller) async {
    try {
      final tracks = await controller.getAudioTracks();
      if (_disposed || _video != controller) return;
      audioTracks = tracks;
      selectedAudio =
          tracks.where((track) => track.isSelected).firstOrNull ??
          (tracks.isNotEmpty ? tracks.first : null);
      _notify();
    } catch (_) {
      // Track enumeration is optional; playback continues without it.
    }
  }

  void _handleValue() {
    final controller = _video;
    if (controller == null || _disposed) return;
    final value = controller.value;
    final changed =
        isPlaying != value.isPlaying || isBuffering != value.isBuffering;
    isPlaying = value.isPlaying;
    isBuffering = value.isBuffering;
    if (value.isInitialized) {
      isLoading = false;
      _updateResolution(controller);
    }

    // A live HLS stream can report an error for one frame (segment boundary,
    // decoder reset, a dropped packet) and go on playing. Reporting that
    // immediately puts "Stream unavailable" over a picture that is running, so
    // errors are confirmed a moment later, and any error already on screen is
    // withdrawn as soon as the stream is playing again.
    if (value.hasError) {
      _scheduleErrorConfirmation(
        controller,
        value.errorDescription ?? 'Unknown playback error',
      );
    } else {
      _errorCheck?.cancel();
      if (errorMessage != null && value.isInitialized) {
        _clearError();
        _notify();
      }
    }
    if (changed) _notify();
  }

  void _scheduleErrorConfirmation(
    VideoPlayerController controller,
    String detail,
  ) {
    if (_errorCheck?.isActive ?? false) return;
    _errorCheck?.cancel();
    _errorCheck = Timer(const Duration(milliseconds: 900), () {
      if (_disposed || _video != controller) return;
      final value = controller.value;
      if (!value.hasError) return;
      // Still broken after the grace period: this is a real failure.
      _handlePlaybackFailure(value.errorDescription ?? detail);
    });
  }

  void _clearError() {
    errorMessage = null;
    errorDetail = null;
    _errorNotified = false;
    isTryingBackup = false;
  }

  void _updateResolution(VideoPlayerController controller) {
    final size = controller.value.size;
    if (size.isEmpty) return;
    final height = size.height;
    final label = height >= 2000
        ? '4K'
        : height >= 1000
        ? '1080p'
        : height >= 700
        ? '720p'
        : '${height.round()}p';
    if (label == resolutionLabel) return;
    resolutionLabel = label;
    _notify();
  }

  void _handlePlaybackFailure(String detail) {
    if (_disposed || _errorNotified) return;
    // Never fail a stream that is demonstrably on screen.
    final live = _video?.value;
    if (live != null &&
        live.isInitialized &&
        live.isPlaying &&
        !live.hasError) {
      return;
    }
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
      final value = _video?.value;
      if (value == null || !value.isInitialized) {
        _logger.warn('Stream timed out while tuning in');
        _handlePlaybackFailure('Stream timed out while tuning in.');
      }
    });
  }

  void _detachCurrent() {
    _video?.removeListener(_handleValue);
    _previousVideo?.dispose();
    _previousVideo = _video;
  }

  Future<void> togglePlayback() async {
    final controller = _video;
    if (controller == null || !controller.value.isInitialized) {
      await retry();
      return;
    }
    if (controller.value.isPlaying) {
      await controller.pause();
      _logger.info('Playback paused');
    } else {
      await controller.play();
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

  Future<void> selectAudio(VideoAudioTrack track) async {
    final controller = _video;
    if (controller == null) return;
    try {
      await controller.selectAudioTrack(track.id);
      selectedAudio = track;
      _logger.info(
        'Audio track selected',
        detail: track.label ?? track.language ?? track.codec ?? 'unnamed',
      );
      _notify();
    } catch (error) {
      _logger.debug('Audio track selection failed', error);
      // Some streams expose a single fixed track; selection is best effort.
    }
  }

  void cycleAspect() {
    aspectMode =
        AspectMode.values[(aspectMode.index + 1) % AspectMode.values.length];
    _logger.info('Aspect mode changed', detail: aspectMode.label);
    _notify();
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
      detail: _video == null ? 'no active stream' : current.name,
    );
    _disposed = true;
    _generation++;
    _watchdog?.cancel();
    _errorCheck?.cancel();
    final controllers = [_video, _previousVideo];
    _video?.removeListener(_handleValue);
    _video = null;
    _previousVideo = null;
    if (keepScreenAwake) unawaited(WakelockPlus.disable());
    for (final controller in controllers) {
      if (controller == null) continue;
      try {
        await controller.setVolume(0);
        await controller.pause();
      } catch (_) {
        // The engine may already be gone; disposal below still runs.
      }
      try {
        await controller.dispose();
      } catch (_) {
        // Nothing left to release.
      }
    }
  }

  @override
  void dispose() {
    unawaited(stopPlayback());
    super.dispose();
  }
}
