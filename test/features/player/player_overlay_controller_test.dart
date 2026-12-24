import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aurenda/features/catalog/domain/entities/channel.dart';
import 'package:aurenda/features/player/application/player_overlay_controller.dart';

const _channel = Channel(
  id: 'a',
  name: 'Alpha News',
  categoryId: 'news',
  number: 12,
);

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
  });

  tearDown(() => container.dispose());

  PlayerOverlayController controller() =>
      container.read(playerOverlayProvider.notifier);
  PlayerOverlayState state() => container.read(playerOverlayProvider);

  test('controls start visible', () {
    expect(state().controlsVisible, isTrue);
    expect(state().zapChannel, isNull);
    expect(state().digits, '');
  });

  test('toggle hides and shows the chrome', () {
    controller().toggleControls();
    expect(state().controlsVisible, isFalse);
    controller().toggleControls();
    expect(state().controlsVisible, isTrue);
  });

  test('controls hide themselves after the idle delay', () {
    fakeAsync((async) {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.listen(playerOverlayProvider, (_, _) {});
      final controller = container.read(playerOverlayProvider.notifier);
      PlayerOverlayState state() => container.read(playerOverlayProvider);

      controller.showControls();
      expect(state().controlsVisible, isTrue);
      async.elapse(const Duration(seconds: 9));
      expect(state().controlsVisible, isFalse);
    });
  });

  test('cancelHide keeps the chrome up past the delay', () {
    fakeAsync((async) {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.listen(playerOverlayProvider, (_, _) {});
      final controller = container.read(playerOverlayProvider.notifier);
      PlayerOverlayState state() => container.read(playerOverlayProvider);

      controller.showControls();
      controller.cancelHide();
      async.elapse(const Duration(seconds: 12));
      expect(state().controlsVisible, isTrue);
    });
  });

  test('a zap announces the channel and clears itself', () {
    fakeAsync((async) {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.listen(playerOverlayProvider, (_, _) {});
      final controller = container.read(playerOverlayProvider.notifier);
      PlayerOverlayState state() => container.read(playerOverlayProvider);

      controller.announceZap(_channel);
      expect(state().zapChannel?.id, 'a');
      async.elapse(const Duration(milliseconds: 1700));
      expect(state().zapChannel, isNull);
    });
  });

  test('digits accumulate, then resolve into a channel number', () {
    fakeAsync((async) {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.listen(playerOverlayProvider, (_, _) {});
      final controller = container.read(playerOverlayProvider.notifier);
      PlayerOverlayState state() => container.read(playerOverlayProvider);

      final typed = <int>[];
      controller.addDigit('1', onComplete: typed.add);
      controller.addDigit('2', onComplete: typed.add);
      expect(state().digits, '12');
      async.elapse(const Duration(milliseconds: 1900));
      expect(state().digits, '');
      expect(typed, [12]);
    });
  });

  test('buffered digits are dropped when the player closes', () {
    fakeAsync((async) {
      final container = ProviderContainer();
      final sub = container.listen(playerOverlayProvider, (_, _) {});
      final controller = container.read(playerOverlayProvider.notifier);
      final typed = <int>[];

      controller.addDigit('1', onComplete: typed.add);
      sub.close();
      container.dispose();
      async.elapse(const Duration(milliseconds: 2000));

      expect(typed, isEmpty);
    });
  });

  test('digit entry is capped at four characters', () {
    fakeAsync((async) {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.listen(playerOverlayProvider, (_, _) {});
      final controller = container.read(playerOverlayProvider.notifier);
      PlayerOverlayState state() => container.read(playerOverlayProvider);

      for (final digit in ['1', '2', '3', '4', '5']) {
        controller.addDigit(digit, onComplete: (_) {});
      }
      expect(state().digits, '5');
      async.elapse(const Duration(milliseconds: 1900));
    });
  });
}
