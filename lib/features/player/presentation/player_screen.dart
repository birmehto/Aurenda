import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_layout.dart';
import '../../../../core/widgets/app_states.dart';
import '../../catalog/domain/entities/channel.dart';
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

  final VideoPlayerController? controller;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final video = controller;
    final value = video?.value;
    if (video == null ||
        value == null ||
        !value.isInitialized ||
        value.size.isEmpty) {
      return const ColoredBox(color: Colors.black);
    }
    final player = VideoPlayer(video);
    return SizedBox.expand(
      child: ColoredBox(
        color: Colors.black,
        child: fit == BoxFit.contain
            ? Center(
                child: AspectRatio(
                  aspectRatio: value.aspectRatio,
                  child: player,
                ),
              )
            : fit == BoxFit.fill
            ? SizedBox.expand(child: player)
            : ClipRect(
                child: FittedBox(
                  fit: fit,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: value.size.width,
                    height: value.size.height,
                    child: player,
                  ),
                ),
              ),
      ),
    );
  }
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  static const _logger = AppLogger('player');

  final FocusNode _rootFocus = FocusNode(debugLabel: 'player-root');
  final FocusNode _playFocus = FocusNode(debugLabel: 'player-play');
  final FocusNode _retryFocus = FocusNode(debugLabel: 'player-retry');

  PlaybackController? _controller;
  AppSettings _settings = const AppSettings();
  late final bool _isTelevision = ref.read(deviceProfileProvider).isTelevision;
  Channel? _lastChannel;
  String? _lastError;
  bool _leaving = false;
  bool _closedLogged = false;

  void _logClosed() {
    if (_closedLogged) return;
    _closedLogged = true;
    _logger.info('Player closed');
  }

  PlayerOverlayController get _overlay =>
      ref.read(playerOverlayProvider.notifier);

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    // Live video belongs in landscape on both phone and TV.
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _settings = ref.read(settingsProvider);
    final repository = ref.read(catalogRepositoryProvider);
    final request = widget.request;
    if (repository == null || request == null) {
      _logger.warn('Player opened without a playback request');
      return;
    }

    final controller = PlaybackController(
      repository: repository,
      request: request,
      preferHls: _settings.preferHls,
      keepScreenAwake: _settings.keepScreenAwake,
      onChannelChanged: _handleChannelChanged,
    );
    _controller = controller;
    _lastChannel = controller.current;
    _logger.info(
      'Player opened',
      detail:
          '${request.queue.length} channels in queue · starting at ${request.index + 1}',
    );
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

    if (key == LogicalKeyboardKey.mediaPlayPause ||
        key == LogicalKeyboardKey.mediaPlay) {
      controller.togglePlayback();
      return KeyEventResult.handled;
    }
    // While the chrome is up, buttons own the arrow keys.
    if (ref.read(playerOverlayProvider).controlsVisible) {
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

  Future<void> _openGuide() async {
    final controller = _controller;
    if (controller == null) return;
    _logger.debug('Channel guide opened');
    final catalog = ref.read(catalogProvider).value;
    _overlay.cancelHide();
    await showChannelGuide(context, controller, (index) {
      final channel = controller.queue[index];
      return catalog?.categoryName(channel.categoryId) ?? 'Live';
    });
    if (!mounted) return;
    _overlay.rescheduleHide();
  }

  Future<void> _openTracks() async {
    final controller = _controller;
    if (controller == null) return;
    _logger.debug('Audio track picker opened');
    _overlay.cancelHide();
    await showTrackSelection(context, controller);
    if (!mounted) return;
    _overlay.rescheduleHide();
  }

  /// Hands the screen back to the app: audio stops, chrome returns and the
  /// device rotates upright again before the player is gone.
  Future<void> _exit() async {
    if (_leaving) return;
    _leaving = true;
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
    _logClosed();
    _overlay.cancelHide();
    unawaited(_controller?.stopPlayback() ?? Future<void>.value());
    await _restoreChrome();
  }

  /// Restores status/navigation bar visibility and the orientation the rest of
  /// the app runs in. Called on the way out and again from [dispose] so an
  /// interrupted pop cannot leave the shell stuck in landscape.
  Future<void> _restoreChrome() async {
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
            ),
          ),
        ),
      ),
    );
  }
}

/// The painted player: video, loading, error and the chrome overlays.
class _PlayerBody extends ConsumerWidget {
  const _PlayerBody({
    required this.controller,
    required this.overlay,
    required this.playFocusNode,
    required this.retryFocusNode,
    required this.onExit,
    required this.onOpenGuide,
    required this.onOpenTracks,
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = AppLayout.of(context);
    final favorites = ref.watch(favoritesProvider);
    final catalog = ref.watch(catalogProvider).value;
    final channel = controller.current;
    final categoryName =
        catalog?.categoryName(channel.categoryId) ?? request?.label ?? 'Live';
    final isFavorite = favorites.contains(channel.id);
    final showError = controller.errorMessage != null;
    final showLoading = controller.isLoading && !showError;
    final overlayController = ref.read(playerOverlayProvider.notifier);

    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: overlayController.toggleControls,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedOpacity(
                opacity:
                    controller.videoController?.value.isInitialized ?? false
                    ? 1
                    : 0,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOut,
                child: RepaintBoundary(
                  child: _VideoSurface(
                    controller: controller.videoController,
                    fit: controller.aspectMode.fit,
                  ),
                ),
              ),
              if (showLoading)
                PlayerLoadingOverlay(
                  channel: channel,
                  tryingBackup: controller.isTryingBackup,
                ),
            ],
          ),
        ),
        if (showError)
          PlayerErrorOverlay(
            channel: channel,
            message: controller.errorMessage!,
            retryFocusNode: retryFocusNode,
            canTryBackup: controller.canTryBackup,
            onRetry: controller.retry,
            onNext: controller.next,
            onBack: onExit,
            onTryBackup: controller.tryBackupStream,
          )
        else
          IgnorePointer(
            ignoring: !overlay.controlsVisible,
            child: AnimatedOpacity(
              opacity: overlay.controlsVisible ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: Column(
                children: [
                  AnimatedSlide(
                    offset: overlay.controlsVisible
                        ? Offset.zero
                        : const Offset(0, -0.08),
                    duration: const Duration(milliseconds: 280),
                    curve: Motion.emphasized,
                    child: PlayerTopBar(
                      channel: channel,
                      categoryName: categoryName,
                      isFavorite: isFavorite,
                      aspectLabel: controller.aspectMode.label,
                      resolution: controller.resolutionLabel,
                      onBack: onExit,
                      onToggleFavorite: () => ref
                          .read(favoritesProvider.notifier)
                          .toggle(channel.id),
                      onTracks: onOpenTracks,
                      onCycleAspect: controller.cycleAspect,
                      showGuide: onOpenGuide,
                      compact: layout.isCompact,
                    ),
                  ),
                  const Spacer(),
                  // While tuning in, the transport would fight the loading
                  // block for attention; the top bar alone stays available.
                  if (!showLoading)
                    AnimatedSlide(
                      offset: overlay.controlsVisible
                          ? Offset.zero
                          : const Offset(0, 0.1),
                      duration: const Duration(milliseconds: 280),
                      curve: Motion.emphasized,
                      child: PlayerBottomBar(
                        channel: channel,
                        categoryName: categoryName,
                        isPlaying: controller.isPlaying,
                        isBuffering: controller.isBuffering,
                        aspectLabel: controller.aspectMode.label,
                        resolution: controller.resolutionLabel,
                        playFocusNode: playFocusNode,
                        onTogglePlay: controller.togglePlayback,
                        onPrevious: controller.previous,
                        onNext: controller.next,
                        onGuide: onOpenGuide,
                        onTracks: onOpenTracks,
                        onCycleAspect: controller.cycleAspect,
                        isFavorite: isFavorite,
                        onToggleFavorite: () => ref
                            .read(favoritesProvider.notifier)
                            .toggle(channel.id),
                        compact: layout.isCompact,
                      ),
                    ),
                ],
              ),
            ),
          ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Motion.emphasized,
          switchOutCurve: Motion.exit,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.12),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: overlay.zapChannel == null
              ? const SizedBox.shrink()
              : ZapToast(
                  key: ValueKey(overlay.zapChannel!.id),
                  channel: overlay.zapChannel!,
                  categoryName:
                      catalog?.categoryName(overlay.zapChannel!.categoryId) ??
                      '',
                ),
        ),
        if (overlay.digits.isNotEmpty)
          ChannelDigitsOverlay(digits: overlay.digits),
      ],
    );
  }
}
