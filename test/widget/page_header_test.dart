import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:aurenda/core/theme/app_theme.dart';
import 'package:aurenda/core/widgets/category_strip.dart';
import 'package:aurenda/core/widgets/page_header.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.dark(),
  home: Scaffold(body: child),
);

void main() {
  group('PageHeader', () {
    testWidgets('renders the title as a header and the subtitle beneath', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const PageHeader(
            title: 'Live TV',
            subtitle: '820 channels across 23 categories',
          ),
        ),
      );

      expect(find.text('Live TV'), findsOneWidget);
      expect(find.text('820 channels across 23 categories'), findsOneWidget);

      final handle = tester.ensureSemantics();
      expect(
        tester.getSemantics(find.text('Live TV')),
        matchesSemantics(label: 'Live TV', isHeader: true),
      );
      handle.dispose();
    });

    testWidgets('omits the subtitle when none is given', (tester) async {
      await tester.pumpWidget(_wrap(const PageHeader(title: 'Settings')));
      expect(find.text('Settings'), findsOneWidget);
      expect(find.byType(Text), findsOneWidget);
    });

    testWidgets('lays out trailing actions', (tester) async {
      var pressed = 0;
      await tester.pumpWidget(
        _wrap(
          PageHeader(
            title: 'Search',
            actions: [
              IconButton(
                onPressed: () => pressed++,
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(pressed, 1);
    });
  });

  group('CategoryStrip', () {
    const items = [
      CategoryStripItem(id: null, label: 'All', count: 820),
      CategoryStripItem(id: 'news', label: 'News', count: 293),
      CategoryStripItem(id: 'music', label: 'Music', count: 62),
    ];

    testWidgets('shows every category with its channel count', (tester) async {
      await tester.pumpWidget(
        _wrap(CategoryStrip(items: items, selectedId: null, onSelect: (_) {})),
      );

      expect(find.text('All'), findsOneWidget);
      expect(find.text('293'), findsOneWidget);
      expect(find.text('Music'), findsOneWidget);
    });

    testWidgets('reports the tapped category id, including the null "All"', (
      tester,
    ) async {
      final taps = <String?>[];
      await tester.pumpWidget(
        _wrap(
          CategoryStrip(items: items, selectedId: 'news', onSelect: taps.add),
        ),
      );

      await tester.tap(find.text('Music'));
      await tester.tap(find.text('All'));
      expect(taps, ['music', null]);
    });

    testWidgets('renders nothing when there are no categories', (tester) async {
      await tester.pumpWidget(
        _wrap(
          CategoryStrip(items: const [], selectedId: null, onSelect: (_) {}),
        ),
      );
      expect(find.byType(Text), findsNothing);
    });
  });
}
