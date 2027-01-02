import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/theme/app_animator.dart';
import '../../../../core/utils/app_layout.dart';
import '../../../../core/widgets/app_states.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/entities/channel.dart';
import '../../favorites/favorites_controller.dart';
import '../../history/history_controller.dart';
import '../../settings/application/settings_controller.dart';
import '../../settings/domain/app_settings.dart';
import '../application/playback_controller.dart';
import '../application/player_overlay_controller.dart';
import '../domain/playback_request.dart';
import 'widgets/player_dialogs.dart';
import 'widgets/player_overlay.dart';

/// Full-screen live player. Playback state lives in [PlaybackController] and
/// chrome state in [playerOverlayProvider]; this widget only owns the focus
/// nodes, orientation and the controller's lifecycle.
class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key, required this.request});

  final PlaybackRequest? request;

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _VideoSurface extends StatelessWidget {
  const _VideoSurface({required this.controller, required this.fit});

  final VideoController? controller;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final video = controller;
    if (video == null) return const ColoredBox(color: Colors.black);
    return ColoredBox(
      color: Colors.black,
      child: Video(
        controller: video,
        fit: fit,
        fill: Colors.black,
        controls: NoVideoControls,
        // Wakelock is managed explicitly by PlayerScreen so pausing, buffering,
        // or switching channels never lets the screen dim or sleep unexpectedly.
        wakelock: false,
      ),
    );
  }
}

class _PlayerScreenState extends ConsumerState<PlayerScreen>
    with WidgetsBindingObserver {
  final FocusNode _rootFocus = FocusNode(debugLabel: 'player-root');
  final FocusNode _playFocus = FocusNode(debugLabel: 'player-play');
  final FocusNode _retryFocus = FocusNode(debugLabel: 'player-retry');

  PlaybackController? _controller;
  AppSettings _settings = const AppSettings();
  late final bool _isTelevision;
  Channel? _lastChannel;
  String? _lastError;
  bool _leaving = false;
  bool _closedLogged = false;

  void _logClosed() {
    if (_closedLogged) return;
    _closedLogged = true;
  }

  PlayerOverlayController get _overlay =>
      ref.read(playerOverlayProvider.notifier);

  bool get _isMobilePlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  void _setWakelock(bool enable) {
    if (enable) {
      unawaited(WakelockPlus.enable().catchError((Object _) {}));
    } else {
      unawaited(WakelockPlus.disable().catchError((Object _) {}));
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _isTelevision = ref.read(deviceProfileProvider).isTelevision;
    if (_isMobilePlatform) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      // Live video belongs in landscape on both phone and TV.
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
    _settings = ref.read(settingsProvider);
    if (_settings.keepScreenAwake) {
      _setWakelock(true);
    }
    final repository = ref.read(catalogRepositoryProvider);
    final request = widget.request;
    if (repository == null || request == null) {
      return;
    }

    final controller = PlaybackController(
      softwareVideo: ref.read(deviceProfileProvider).needsSoftwareVideo,
      repository: repository,
      request: request,
      preferHls: _settings.preferHls,
      keepScreenAwake: _settings.keepScreenAwake,
      onChannelChanged: _handleChannelChanged,
    );
    _controller = controller;
    _lastChannel = controller.current;
    controller.addListener(_handleControllerChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _overlay.showControls();
      _playFocus.requestFocus();
    });
  }

  void _handleChannelChanged(Channel channel) {
    if (!mounted) return;
    ref.read(historyProvider.notifier).record(channel.id);
    if (_lastChannel != null && _lastChannel!.id != channel.id) {
      _overlay.announceZap(channel);
    }
    _lastChannel = channel;
  }

  /// Playback state rebuilds come from the [AnimatedBuilder] around the tree;
  /// this listener only moves focus when a failure lands.
  void _handleControllerChange() {
    if (!mounted) return;
    final error = _controller?.errorMessage;
    if (error != null && error != _lastError) {
      _lastError = error;
      _overlay.cancelHide();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _retryFocus.requestFocus();
      });
    } else if (error == null) {
      _lastError = null;
    }
  }

  KeyEventResult _onKey(KeyEvent event) {
    final controller = _controller;
    if (controller == null || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.keyM) {
      controller.toggleMute();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyL) {
      _overlay.toggleLock();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.mediaPlayPause ||
        key == LogicalKeyboardKey.mediaPlay) {
      controller.togglePlayback();
      return KeyEventResult.handled;
    }
    if (ref.read(playerOverlayProvider).controlsLocked) {
      _overlay.showControls();
      return KeyEventResult.handled;
    }
    // While the chrome is up, buttons own the arrow keys, and navigating resets
    // the auto-hide timer so controls never disappear while focused.
    if (ref.read(playerOverlayProvider).controlsVisible) {
      _overlay.rescheduleHide();
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.arrowLeft) {
      controller.previous();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      controller.next();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.gameButtonA) {
      _overlay.showControls();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _playFocus.requestFocus();
      });
      return KeyEventResult.handled;
    }

    final character = event.character;
    if (character != null && RegExp(r'^[0-9]$').hasMatch(character)) {
      _overlay.addDigit(
        character,
        onComplete: (number) => controller.playByNumber(number),
      );
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _restorePlayerFocus() {
    if (!mounted) return;
    _overlay.rescheduleHide();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(playerOverlayProvider).controlsVisible) {
        _playFocus.requestFocus();
      } else {
        _rootFocus.requestFocus();
      }
    });
  }

  Future<void> _openGuide() async {
    final controller = _controller;
    if (controller == null) return;
    final catalog = ref.read(catalogProvider).value;
    _overlay.cancelHide();
    await showChannelGuide(context, controller, (index) {
      final channel = controller.queue[index];
      return catalog?.categoryName(channel.categoryId) ?? 'Live';
    });
    _restorePlayerFocus();
  }

  Future<void> _openTracks() async {
    final controller = _controller;
    if (controller == null) return;
    _overlay.cancelHide();
    await showTrackSelection(context, controller);
    _restorePlayerFocus();
  }

  Future<void> _openSpeed() async {
    final controller = _controller;
    if (controller == null) return;
    _overlay.cancelHide();
    await showSpeedSelection(context, controller);
    _restorePlayerFocus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_leaving || !_settings.keepScreenAwake) return;
    if (state == AppLifecycleState.resumed) {
      _setWakelock(true);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _setWakelock(false);
    }
  }

  /// Hands the screen back to the app: audio stops, chrome returns and the
  /// device rotates upright again before the player is gone.
  Future<void> _exit() async {
    if (_leaving) return;
    _leaving = true;
    _setWakelock(false);
    _logClosed();
    _overlay.cancelHide();
    unawaited(_controller?.stopPlayback() ?? Future<void>.value());
    await _restoreChrome();
    if (!mounted) return;
    context.pop();
  }

  /// Runs while the popped route is still mounted, so the platform-side
  /// orientation and system chrome changes reliably take effect.
  Future<void> _onPopped() async {
    if (_leaving) return;
    _leaving = true;
    _setWakelock(false);
    _logClosed();
    _overlay.cancelHide();
    unawaited(_controller?.stopPlayback() ?? Future<void>.value());
    await _restoreChrome();
  }

  /// Restores status/navigation bar visibility and the orientation the rest of
  /// the app runs in. Called on the way out and again from [dispose] so an
  /// interrupted pop cannot leave the shell stuck in landscape.
  Future<void> _restoreChrome() async {
    if (!_isMobilePlatform) return;
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations(
      _isTelevision
          ? const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]
          : const [DeviceOrientation.portraitUp],
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _setWakelock(false);
    _controller?.removeListener(_handleControllerChange);
    unawaited(_controller?.stopPlayback() ?? Future<void>.value());
    unawaited(_restoreChrome());
    _rootFocus.dispose();
    _playFocus.dispose();
    _retryFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final overlay = ref.watch(playerOverlayProvider);
    if (controller == null || widget.request == null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: ErrorState(
            title: 'This channel is not available',
            message: 'The stream could not be prepared. Go back and choose another channel.',
            icon: Icons.tv_off_rounded,
            retryLabel: 'Back',
            onRetry: _exit,
          ),
        ),
      );
    }

    return PopScope(
      // System back pops the player route itself; the stream is stopped and
      // the phone turned upright as that pop begins.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) unawaited(_onPopped());
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Focus(
          focusNode: _rootFocus,
          autofocus: true,
          onKeyEvent: (_, event) => _onKey(event),
          child: AnimatedBuilder(
            animation: controller,
            builder: (context, _) => _PlayerBody(
              controller: controller,
              overlay: overlay,
              request: widget.request,
              playFocusNode: _playFocus,
              retryFocusNode: _retryFocus,
              onExit: _exit,
              onOpenGuide: _openGuide,
              onOpenTracks: _openTracks,
              onOpenSpeed: _openSpeed,
            ),
          ),
        ),
      ),
    );
  }
}

/// The painted player: video, gestures, loading, error and the chrome overlays.
class _PlayerBody extends ConsumerStatefulWidget {
  const _PlayerBody({
    required this.controller,
    required this.overlay,
    required this.playFocusNode,
    required this.retryFocusNode,
    required this.onExit,
    required this.onOpenGuide,
    required this.onOpenTracks,
    required this.onOpenSpeed,
    required this.request,
  });

  final PlaybackController controller;
  final PlaybackRequest? request;
  final PlayerOverlayState overlay;
  final FocusNode playFocusNode;
  final FocusNode retryFocusNode;
  final VoidCallback onExit;
  final VoidCallback onOpenGuide;
  final VoidCallback onOpenTracks;
  final VoidCallback onOpenSpeed;

  @override
  ConsumerState<_PlayerBody> createState() => _PlayerBodyState();
}

class _PlayerBodyState extends ConsumerState<_PlayerBody> {
  Timer? _volumeHudTimer;
  Timer? _doubleTapTimer;
  bool _showVolumeHud = false;
  bool? _doubleTapForward;

  @override
  void dispose() {
    _volumeHudTimer?.cancel();
    _doubleTapTimer?.cancel();
    super.dispose();
  }

  void _triggerDoubleTap(TapDownDetails details, BoxConstraints constraints) {
    if (widget.overlay.controlsLocked || !widget.controller.hasQueue) return;
    final forward = details.localPosition.dx >= constraints.maxWidth / 2;
    HapticFeedback.selectionClick();
    if (forward) {
      widget.controller.next();
    } else {
      widget.controller.previous();
    }
    setState(() => _doubleTapForward = forward);
    _doubleTapTimer?.cancel();
    _doubleTapTimer = Timer(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _doubleTapForward = null);
    });
  }

  void _handleVolumeDrag(DragUpdateDetails details) {
    if (widget.overlay.controlsLocked) return;
    final delta = -(details.primaryDelta ?? 0) * 0.45;
    if (delta == 0) return;
    widget.controller.setVolume(widget.controller.volume + delta);
    if (!_showVolumeHud) setState(() => _showVolumeHud = true);
    _volumeHudTimer?.cancel();
    _volumeHudTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _showVolumeHud = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final overlay = widget.overlay;
    final layout = AppLayout.of(context);
    final channel = controller.current;
    final isFavorite = ref.watch(
      favoritesProvider.select((favorites) => favorites.contains(channel.id)),
    );
    final catalogCategory = ref.watch(
      catalogProvider.select(
        (state) => state.value?.categoryName(channel.categoryId),
      ),
    );
    final categoryName = catalogCategory ?? widget.request?.label ?? 'Live';
    final zapChannel = overlay.zapChannel;
    final zapCategoryName = zapChannel == null
        ? ''
        : ref.watch(
            catalogProvider.select(
              (state) => state.value?.categoryName(zapChannel.categoryId) ?? '',
            ),
          );
    final showError = controller.errorMessage != null;
    final showLoading = controller.isLoading && !showError;
    final overlayController = ref.read(playerOverlayProvider.notifier);

    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: overlayController.toggleControls,
            onDoubleTapDown: (details) =>
                _triggerDoubleTap(details, constraints),
            onDoubleTap: () {},
            onVerticalDragUpdate: _handleVolumeDrag,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Keep the Video texture directly attached to the view tree
                // without AnimatedOpacity/RepaintBoundary wrappers, which can
                // cause black frames on Android Impeller/OpenGLES.
                _VideoSurface(
                  controller: controller.videoController,
                  fit: controller.aspectMode.fit,
                ),
                IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: controller.isVideoReady ? 0 : 1,
                    duration: AppAnimator.duration(
                      context,
                      AppAnimator.overlay,
                    ),
                    curve: AppAnimator.standard,
                    child: const ColoredBox(color: Colors.black),
                  ),
                ),
                if (showLoading)
                  PlayerLoadingOverlay(
                    channel: channel,
                    tryingBackup: controller.isTryingBackup,
                  ),
                AnimatedSwitcher(
                  duration: AppAnimator.duration(context, AppAnimator.fast),
                  transitionBuilder: AppAnimator.fadeTransition,
                  child:
                      !showLoading &&
                          !showError &&
                          controller.isBuffering &&
                          controller.isPlaying
                      ? const PlayerBufferingPill(key: ValueKey('buffering'))
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          if (showError)
            PlayerErrorOverlay(
              channel: channel,
              message: controller.errorMessage!,
              retryFocusNode: widget.retryFocusNode,
              canTryBackup: controller.canTryBackup,
              onRetry: controller.retry,
              onNext: controller.next,
              onBack: widget.onExit,
              canGoNext: controller.hasQueue,
              onTryBackup: controller.tryBackupStream,
            )
          else if (overlay.controlsLocked)
            ExcludeFocus(
              excluding: !overlay.controlsVisible,
              child: IgnorePointer(
                ignoring: !overlay.controlsVisible,
                child: AnimatedOpacity(
                  opacity: overlay.controlsVisible ? 1 : 0,
                  duration: AppAnimator.duration(context, AppAnimator.normal),
                  child: LockedControlsPill(
                    onUnlock: () {
                      HapticFeedback.selectionClick();
                      overlayController.toggleLock();
                    },
                  ),
                ),
              ),
            )
          else
            ExcludeFocus(
              excluding: !overlay.controlsVisible,
              child: IgnorePointer(
                ignoring: !overlay.controlsVisible,
                child: AnimatedOpacity(
                  opacity: overlay.controlsVisible ? 1 : 0,
                  duration: AppAnimator.duration(context, AppAnimator.normal),
                  child: FocusTraversalGroup(
                    child: Column(
                      children: [
                        AnimatedSlide(
                          offset: overlay.controlsVisible
                              ? Offset.zero
                              : const Offset(0, -0.08),
                          duration: AppAnimator.duration(
                            context,
                            AppAnimator.overlay,
                          ),
                          curve: AppAnimator.emphasized,
                          child: PlayerTopBar(
                            channel: channel,
                            categoryName: categoryName,
                            isFavorite: isFavorite,
                            queueIndex: controller.index,
                            queueLength: controller.queue.length,
                            onBack: widget.onExit,
                            onToggleFavorite: () => ref
                                .read(favoritesProvider.notifier)
                                .toggle(channel.id),
                            onToggleLock: () {
                              HapticFeedback.selectionClick();
                              overlayController.toggleLock();
                            },
                            compact: layout.isCompact,
                          ),
                        ),
                        const Spacer(),
                        if (!showLoading)
                          AnimatedSlide(
                            offset: overlay.controlsVisible
                                ? Offset.zero
                                : const Offset(0, 0.1),
                            duration: AppAnimator.duration(
                              context,
                              AppAnimator.overlay,
                            ),
                            curve: AppAnimator.emphasized,
                            child: PlayerBottomBar(
                              channel: channel,
                              categoryName: categoryName,
                              isPlaying: controller.isPlaying,
                              isBuffering: controller.isBuffering,
                              isMuted: controller.isMuted,
                              aspectLabel: controller.aspectMode.label,
                              playbackRate: controller.playbackRate,
                              resolution: controller.resolutionLabel,
                              canTryBackup: controller.canTryBackup,
                              playFocusNode: widget.playFocusNode,
                              onTogglePlay: controller.togglePlayback,
                              onPrevious: controller.previous,
                              onNext: controller.next,
                              onToggleMute: () {
                                HapticFeedback.selectionClick();
                                controller.toggleMute();
                              },
                              onGuide: widget.onOpenGuide,
                              onTracks: widget.onOpenTracks,
                              onSpeed: widget.onOpenSpeed,
                              onCycleAspect: controller.cycleAspect,
                              onTryBackup: controller.tryBackupStream,
                              compact: layout.isCompact,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          AnimatedSwitcher(
            duration: AppAnimator.duration(context, AppAnimator.fast),
            transitionBuilder: AppAnimator.fadeTransition,
            child: _doubleTapForward == null
                ? const SizedBox.shrink()
                : PlayerDoubleTapHud(
                    key: ValueKey(_doubleTapForward),
                    forward: _doubleTapForward!,
                  ),
          ),
          AnimatedSwitcher(
            duration: AppAnimator.duration(context, AppAnimator.fast),
            transitionBuilder: AppAnimator.fadeTransition,
            child: _showVolumeHud
                ? PlayerVolumeHud(
                    key: const ValueKey('vol-hud'),
                    volume: controller.volume,
                  )
                : const SizedBox.shrink(),
          ),
          AnimatedSwitcher(
            duration: AppAnimator.duration(context, AppAnimator.normal),
            switchInCurve: AppAnimator.emphasized,
            switchOutCurve: AppAnimator.exit,
            transitionBuilder: AppAnimator.fadeTransition,
            child: zapChannel == null
                ? const SizedBox.shrink()
                : ZapToast(
                    key: ValueKey(zapChannel.id),
                    channel: zapChannel,
                    categoryName: zapCategoryName,
                  ),
          ),
          if (overlay.digits.isNotEmpty)
            ChannelDigitsOverlay(digits: overlay.digits),
        ],
      ),
    );
  }
}
