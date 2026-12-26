import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

import '../../catalog/domain/entities/channel.dart';

/// Everything the player chrome needs to render: whether the controls are
/// visible, whether touch controls are locked, the channel announced by the
/// zap toast, and the digits being typed on a remote.
@immutable
class PlayerOverlayState {
  const PlayerOverlayState({
    this.controlsVisible = true,
    this.controlsLocked = false,
    this.zapChannel,
    this.digits = '',
  });

  final bool controlsVisible;
  final bool controlsLocked;
  final Channel? zapChannel;
  final String digits;

  PlayerOverlayState copyWith({
    bool? controlsVisible,
    bool? controlsLocked,
    Channel? zapChannel,
    bool clearZap = false,
    String? digits,
  }) => PlayerOverlayState(
    controlsVisible: controlsVisible ?? this.controlsVisible,
    controlsLocked: controlsLocked ?? this.controlsLocked,
    zapChannel: clearZap ? null : (zapChannel ?? this.zapChannel),
    digits: digits ?? this.digits,
  );
}

/// Owns the player's transient UI timers (auto-hide, zap toast, digit entry).
/// Keeping them in a notifier means the screen never calls setState for chrome
/// changes and the timers are cancelled as soon as the route is disposed.
class PlayerOverlayController extends Notifier<PlayerOverlayState> {
  Timer? _hideTimer;
  Timer? _zapTimer;
  Timer? _digitTimer;

  static const hideDelay = Duration(seconds: 8);
  static const zapDuration = Duration(milliseconds: 1600);
  static const digitDelay = Duration(milliseconds: 1800);
  static const maxDigits = 4;

  @override
  PlayerOverlayState build() {
    ref.onDispose(_cancelTimers);
    return const PlayerOverlayState();
  }

  void _cancelTimers() {
    _hideTimer?.cancel();
    _zapTimer?.cancel();
    _digitTimer?.cancel();
  }

  void showControls() {
    if (!state.controlsVisible) {
      state = state.copyWith(controlsVisible: true);
    }
    _scheduleHide();
  }

  void hideControls() {
    _hideTimer?.cancel();
    if (!state.controlsVisible) return;
    state = state.copyWith(controlsVisible: false);
  }

  /// Toggles the chrome, used by the tap-to-show gesture.
  void toggleControls() {
    if (state.controlsVisible) {
      hideControls();
    } else {
      showControls();
    }
  }

  /// Locks or unlocks accidental-tap protection. Locking hides the main
  /// transport immediately so the screen stays clear while watching.
  void toggleLock() {
    final locking = !state.controlsLocked;
    state = state.copyWith(controlsLocked: locking, controlsVisible: true);
    _scheduleHide();
  }

  /// Hides the controls again after the idle delay, unless something is
  /// holding them open (an error, a dialog).
  void _scheduleHide({bool enabled = true}) {
    _hideTimer?.cancel();
    if (!enabled || !state.controlsVisible) return;
    _hideTimer = Timer(
      state.controlsLocked ? const Duration(seconds: 3) : hideDelay,
      () {
        if (ref.mounted) hideControls();
      },
    );
  }

  /// Restarts the idle timer, e.g. after a dialog closes.
  void rescheduleHide() => _scheduleHide();

  void cancelHide() => _hideTimer?.cancel();

  void announceZap(Channel channel) {
    _zapTimer?.cancel();
    state = state.copyWith(zapChannel: channel);
    _zapTimer = Timer(zapDuration, () {
      if (ref.mounted) state = state.copyWith(clearZap: true);
    });
  }

  /// Accumulates remote-control digits and reports the channel number once the
  /// viewer stops typing.
  void addDigit(String digit, {required void Function(int number) onComplete}) {
    final next = state.digits.length >= maxDigits
        ? digit
        : '${state.digits}$digit';
    state = state.copyWith(digits: next);
    _digitTimer?.cancel();
    _digitTimer = Timer(digitDelay, () {
      // The route can close while digits are buffered; never notify the
      // disposed player or mutate state after disposal.
      if (!ref.mounted) return;
      final number = int.tryParse(next);
      state = state.copyWith(digits: '');
      if (number != null) onComplete(number);
    });
  }
}

final playerOverlayProvider =
    NotifierProvider.autoDispose<PlayerOverlayController, PlayerOverlayState>(
      PlayerOverlayController.new,
    );
