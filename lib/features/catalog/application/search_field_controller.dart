import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'catalog_providers.dart';

/// Owns the search field's controller and focus node for the route's lifetime.
class SearchField {
  SearchField(String initial)
    : controller = TextEditingController(text: initial),
      focusNode = FocusNode(debugLabel: 'search-field');

  final TextEditingController controller;
  final FocusNode focusNode;

  void dispose() {
    controller.dispose();
    focusNode.dispose();
  }
}

final searchFieldProvider = Provider.autoDispose<SearchField>((ref) {
  final field = SearchField(ref.read(searchQueryProvider));
  ref.onDispose(field.dispose);
  // Keep the text field in sync when a recent search or channel chip sets
  // the query from outside the field.
  ref.listen<String>(searchQueryProvider, (previous, next) {
    if (field.controller.text == next) return;
    field.controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  });
  return field;
});
