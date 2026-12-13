import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_layout.dart';
import '../../../../core/widgets/app_states.dart';
import '../../catalog/domain/entities/channel.dart';
import '../../settings/domain/app_settings.dart';
import '../domain/playback_request.dart';
import '../application/playback_controller.dart';
import 'widgets/player_dialogs.dart';
import 'widgets/player_overlay.dart';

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
  final FocusNode _rootFocus = FocusNode(debugLabel: 'player-root');
  final FocusNode _playFocus = FocusNode(debugLabel: 'player-play');
  final FocusNode _retryFocus = FocusNode(debugLabel: 'player-retry');

  PlaybackController? _controller;
  AppSettings _settings = const AppSettings();
  Timer? _hideTimer;
  Timer? _zapTimer;
  Timer? _digitTimer;
  bool _controlsVisible = true;
  Channel? _lastChannel;
  Channel? _zapChannel;
  String _digits = '';
  String? _lastError;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    // Live video belongs in landscape: rotate as soon as playback opens, while
    // still following the sensor if the viewer turns the device back.
    final isTelevision = ref.read(deviceProfileProvider).isTelevision;
    SystemChrome.setPreferredOrientations(
      isTelevision
          ? const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
          : const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ],
    );
    _settings = ref.read(settingsProvider);
    final repository = ref.read(catalogRepositoryProvider);
    final request = widget.request;
    if (repository == null || request == null) return;

    final controller = PlaybackController(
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
      if (mounted) _showControls(focusPlay: true);
    });
  }

  void _handleChannelChanged(Channel channel) {
    if (!mounted) return;
    ref.read(historyProvider.notifier).record(channel.id);
    if (_lastChannel != null && _lastChannel!.id != channel.id) {
      _showZap(channel);
    }
    _lastChannel = channel;
  }

  void _showZap(Channel channel) {
    _zapTimer?.cancel();
    setState(() => _zapChannel = channel);
    _zapTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _zapChannel = null);
    });
  }

  void _handleControllerChange() {
    if (!mounted) return;
    final error = _controller?.errorMessage;
    if (error != null && error != _lastError) {
      _lastError = error;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _retryFocus.requestFocus();
      });
    } else if (error == null) {
      _lastError = null;
    }
    setState(() {});
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (!_controlsVisible) return;
    _hideTimer = Timer(const Duration(seconds: 8), () {
      if (!mounted) return;
      if (_controller?.errorMessage != null) return;
      _hideControls();
    });
  }

  void _showControls({bool focusPlay = false}) {
    if (!mounted) return;
    setState(() => _controlsVisible = true);
    if (focusPlay) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _playFocus.requestFocus();
      });
    }
    _scheduleHide();
  }

  void _hideControls() {
    if (!mounted) return;
    setState(() => _controlsVisible = false);
    _rootFocus.requestFocus();
  }

  void _toggleControls() {
    if (_controlsVisible) {
      _hideControls();
    } else {
      _showControls();
    }
  }

  void _addDigit(String digit) {
    _digits = (_digits + digit).length > 4 ? digit : _digits + digit;
    setState(() {});
    _digitTimer?.cancel();
    _digitTimer = Timer(const Duration(milliseconds: 1800), () {
      final number = int.tryParse(_digits);
      _digits = '';
      if (mounted) setState(() {});
      if (number != null) _controller?.playByNumber(number);
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final controller = _controller;
    if (controller == null) return KeyEventResult.ignored;
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.mediaPlayPause ||
        key == LogicalKeyboardKey.mediaPlay) {
      controller.togglePlayback();
      return KeyEventResult.handled;
    }

    if (_controlsVisible) return KeyEventResult.ignored;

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
      _showControls(focusPlay: true);
      return KeyEventResult.handled;
    }

    final character = event.character;
    if (character != null && RegExp(r'^[0-9]$').hasMatch(character)) {
      _addDigit(character);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  Future<void> _openGuide() async {
    final controller = _controller;
    if (controller == null) return;
    final catalog = ref.read(catalogProvider).value;
    _hideTimer?.cancel();
    await showChannelGuide(context, controller, (index) {
      final channel = controller.queue[index];
      return catalog?.categoryName(channel.categoryId) ?? 'Live';
    });
    if (!mounted) return;
    _scheduleHide();
  }

  Future<void> _openTracks() async {
    final controller = _controller;
    if (controller == null) return;
    _hideTimer?.cancel();
    await showTrackSelection(context, controller);
    if (!mounted) return;
    _scheduleHide();
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    final isTv = ref.read(deviceProfileProvider).isTelevision;
    SystemChrome.setPreferredOrientations(
      isTv
          ? const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]
          : const [DeviceOrientation.portraitUp],
    );
    _hideTimer?.cancel();
    _zapTimer?.cancel();
    _digitTimer?.cancel();
    _controller?.removeListener(_handleControllerChange);
    _controller?.dispose();
    _rootFocus.dispose();
    _playFocus.dispose();
    _retryFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final request = widget.request;
    if (controller == null || request == null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: ErrorState(
            title: 'This channel is not available',
            message: 'The stream could not be prepared. Go back and choose another channel.',
            icon: Icons.tv_off_rounded,
            retryLabel: 'Back',
            onRetry: () => context.pop(),
          ),
        ),
      );
    }

    final layout = AppLayout.of(context);
    final favorites = ref.watch(favoritesProvider);
    final catalog = ref.watch(catalogProvider).value;
    final channel = controller.current;
    final categoryName =
        catalog?.categoryName(channel.categoryId) ?? request.label;
    final isFavorite = favorites.contains(channel.id);
    final showLoading = controller.isLoading && controller.errorMessage == null;
    final showError = controller.errorMessage != null;

    return PopScope(
      canPop: !_controlsVisible,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _hideControls();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Focus(
          focusNode: _rootFocus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _toggleControls,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _VideoSurface(
                      controller: controller.videoController,
                      fit: controller.aspectMode.fit,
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
                  retryFocusNode: _retryFocus,
                  canTryBackup: controller.canTryBackup,
                  onRetry: controller.retry,
                  onNext: controller.next,
                  onBack: () => context.pop(),
                  onTryBackup: controller.tryBackupStream,
                ),
              if (!showError)
                AnimatedOpacity(
                  opacity: _controlsVisible ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: IgnorePointer(
                    ignoring: !_controlsVisible,
                    child: Column(
                      children: [
                        PlayerTopBar(
                          channel: channel,
                          categoryName: categoryName,
                          isFavorite: isFavorite,
                          aspectLabel: controller.aspectMode.label,
                          resolution: controller.resolutionLabel,
                          onBack: () => context.pop(),
                          onToggleFavorite: () => ref
                              .read(favoritesProvider.notifier)
                              .toggle(channel.id),
                          onTracks: _openTracks,
                          onCycleAspect: controller.cycleAspect,
                          showGuide: _openGuide,
                          compact: layout.isCompact,
                        ),
                        const Spacer(),
                        PlayerBottomBar(
                          channel: channel,
                          categoryName: categoryName,
                          isPlaying: controller.isPlaying,
                          isBuffering: controller.isBuffering,
                          aspectLabel: controller.aspectMode.label,
                          resolution: controller.resolutionLabel,
                          playFocusNode: _playFocus,
                          onTogglePlay: controller.togglePlayback,
                          onPrevious: controller.previous,
                          onNext: controller.next,
                          onGuide: _openGuide,
                          onTracks: _openTracks,
                          onCycleAspect: controller.cycleAspect,
                          isFavorite: isFavorite,
                          onToggleFavorite: () => ref
                              .read(favoritesProvider.notifier)
                              .toggle(channel.id),
                          compact: layout.isCompact,
                        ),
                      ],
                    ),
                  ),
                ),
              if (controller.isBuffering &&
                  controller.isPlaying &&
                  !showLoading &&
                  !showError)
                const IgnorePointer(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: SafeArea(
                      child: Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: SizedBox(
                          width: 130,
                          child: LinearProgressIndicator(
                            minHeight: 2.5,
                            color: AppColors.accent,
                            backgroundColor: Colors.white12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (_zapChannel != null)
                ZapToast(
                  channel: _zapChannel!,
                  categoryName:
                      catalog?.categoryName(_zapChannel!.categoryId) ?? '',
                ),
              if (_digits.isNotEmpty) ChannelDigitsOverlay(digits: _digits),
            ],
          ),
        ),
      ),
    );
  }
}
