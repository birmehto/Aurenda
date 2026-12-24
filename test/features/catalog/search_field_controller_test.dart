import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:aurenda/features/catalog/application/catalog_providers.dart';
import 'package:aurenda/features/catalog/application/search_field_controller.dart';

void main() {
  test('search field starts with the current query', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(searchQueryProvider.notifier).update('101');
    final sub = container.listen(searchFieldProvider, (_, _) {});
    addTearDown(sub.close);

    expect(container.read(searchFieldProvider).controller.text, '101');
  });

  test('external query updates mirror into the field controller', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final sub = container.listen(searchFieldProvider, (_, _) {});
    addTearDown(sub.close);
    final field = container.read(searchFieldProvider);
    expect(field.controller.text, isEmpty);

    container.read(searchQueryProvider.notifier).update('news');

    expect(field.controller.text, 'news');
    expect(field.controller.selection.baseOffset, 4);
  });

  test('matching query updates do not reset the field selection', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final sub = container.listen(searchFieldProvider, (_, _) {});
    addTearDown(sub.close);
    final field = container.read(searchFieldProvider);
    field.controller.value = const TextEditingValue(
      text: 'sports',
      selection: TextSelection.collapsed(offset: 2),
    );

    container.read(searchQueryProvider.notifier).update('sports');

    expect(field.controller.text, 'sports');
    expect(field.controller.selection.baseOffset, 2);
  });
}
