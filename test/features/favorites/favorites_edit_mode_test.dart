import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aurenda/features/favorites/presentation/favorites_screen.dart';

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  test('edit mode starts off and toggles', () {
    expect(container.read(favoritesEditModeProvider), isFalse);
    container.read(favoritesEditModeProvider.notifier).toggle();
    expect(container.read(favoritesEditModeProvider), isTrue);
    container.read(favoritesEditModeProvider.notifier).exit();
    expect(container.read(favoritesEditModeProvider), isFalse);
  });
}
