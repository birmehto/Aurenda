import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aurenda/core/theme/app_theme.dart';
import 'package:aurenda/core/widgets/app_states.dart';
import 'package:aurenda/core/widgets/channel_logo.dart';
import 'package:aurenda/features/catalog/domain/entities/channel.dart';
import 'package:aurenda/features/catalog/presentation/widgets/channel_tile.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.dark(),
  home: Scaffold(
    backgroundColor: Colors.black,
    body: Center(child: child),
  ),
);

void main() {
  const channel = Channel(
    id: 'demo-news-0',
    name: 'Aurora News 24',
    categoryId: 'news',
    number: 101,
  );

  group('ChannelTile', () {
    testWidgets('renders the channel name, category and number', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 300,
            child: ChannelTile(
              channel: channel,
              categoryName: 'News',
              onSelect: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Aurora News 24'), findsOneWidget);
      expect(find.text('News'), findsOneWidget);
      expect(find.text('CH 101'), findsOneWidget);
      expect(find.byType(LiveDot), findsOneWidget);
    });

    testWidgets('activates with the keyboard when focused', (tester) async {
      var selected = false;
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 300,
            child: ChannelTile(
              channel: channel,
              categoryName: 'News',
              autofocus: true,
              onSelect: () => selected = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(selected, isTrue);
    });

    testWidgets('activates with a tap', (tester) async {
      var selected = false;
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 300,
            child: ChannelTile(
              channel: channel,
              categoryName: 'News',
              onSelect: () => selected = true,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(ChannelTile));
      await tester.pump();
      expect(selected, isTrue);
    });

    testWidgets('uses a short channel number on very narrow tiles', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 140,
            child: ChannelTile(channel: channel, onSelect: () {}),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('CH 101'), findsNothing);
      expect(find.text('101'), findsOneWidget);
    });
  });

  group('EmptyState', () {
    testWidgets('renders the action and invokes it', (tester) async {
      var pressed = false;
      await tester.pumpWidget(
        _wrap(
          EmptyState(
            icon: Icons.favorite_border_rounded,
            title: 'No favourites yet',
            message: 'Tap the heart on a channel to keep it here.',
            actionLabel: 'Browse live',
            onAction: () => pressed = true,
          ),
        ),
      );

      expect(find.text('No favourites yet'), findsOneWidget);
      await tester.tap(find.text('Browse live'));
      await tester.pump();
      expect(pressed, isTrue);
    });
  });
}
