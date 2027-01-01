import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:airlit/core/di/providers.dart';
import 'package:airlit/core/theme/app_theme.dart';
import 'package:airlit/features/catalog/application/catalog_providers.dart';
import 'package:airlit/features/catalog/domain/entities/catalog.dart';
import 'package:airlit/features/catalog/domain/entities/category.dart';
import 'package:airlit/features/catalog/domain/entities/channel.dart';
import 'package:airlit/features/catalog/presentation/widgets/channel_list.dart';
import 'package:airlit/features/catalog/presentation/widgets/channel_row.dart';
import 'package:airlit/features/favorites/favorites_controller.dart';
import 'package:airlit/features/favorites/presentation/favorites_screen.dart';

Catalog _makeCatalog(List<Channel> channels) => Catalog(
  categories: const [Category(id: 'news', name: 'News', sortOrder: 0)],
  channels: channels,
  byCategory: {'news': channels},
  session: const ProviderSession(
    providerName: 'Demo',
    kind: ProviderKind.demo,
    isDemo: true,
  ),
);

class _StaticCatalog extends CatalogController {
  _StaticCatalog(this._catalog);

  final Catalog _catalog;

  @override
  Future<Catalog> build() async => _catalog;
}

void main() {
  testWidgets('ChannelRow renders large channel numbers without overflow', (
    tester,
  ) async {
    var toggled = false;
    var selected = false;
    const channel = Channel(
      id: 'ch-12345',
      name: 'International 24x7 World News Broadcast Network',
      categoryId: 'news',
      number: 12345,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: ChannelRow(
              channel: channel,
              categoryName: 'News',
              isFavorite: false,
              onToggleFavorite: () => toggled = true,
              onSelect: () => selected = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('12345'), findsOneWidget);
    expect(find.text('News'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.favorite_border_rounded));
    expect(toggled, isTrue);

    await tester.tap(find.text(channel.name));
    expect(selected, isTrue);
  });

  testWidgets('ChannelList inserts inlineAd only after threshold', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final channels = List<Channel>.generate(
      10,
      (i) => Channel(
        id: 'ch-$i',
        name: 'Channel $i',
        categoryId: 'news',
        number: i + 1,
      ),
    );
    final catalog = _makeCatalog(channels);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: ChannelList(
              channels: channels,
              catalog: catalog,
              label: 'News',
              inlineAdAfterCount: 4,
              inlineAd: const SizedBox(
                key: ValueKey('list-inline-ad'),
                height: 72,
                child: Text('Sponsored slot'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('list-inline-ad')), findsOneWidget);
    expect(find.text('Channel 0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('FavoritesScreen supports removing with Undo', (tester) async {
    SharedPreferences.setMockInitialValues({
      'aura.favorites.v1': ['ch-1'],
    });
    final preferences = await SharedPreferences.getInstance();
    const channel = Channel(
      id: 'ch-1',
      name: 'Metro News',
      categoryId: 'news',
      number: 7,
    );
    final catalog = _makeCatalog([channel]);

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        catalogProvider.overrideWith(() => _StaticCatalog(catalog)),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const FavoritesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Metro News'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove Metro News from saved'));
    await tester.pumpAndSettle();

    expect(find.text('No saved channels'), findsOneWidget);
    expect(find.text('Removed Metro News'), findsOneWidget);
    expect(container.read(favoritesProvider), isEmpty);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(find.text('Metro News'), findsOneWidget);
    expect(container.read(favoritesProvider), contains('ch-1'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('ChannelList scrolls smoothly when dragging on a ChannelRow', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final channels = List<Channel>.generate(
      40,
      (i) => Channel(
        id: 'scroll-$i',
        name: 'Broadcast $i',
        categoryId: 'news',
        number: i + 1,
      ),
    );
    final catalog = _makeCatalog(channels);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: ChannelList(
              channels: channels,
              catalog: catalog,
              label: 'News',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Broadcast 0'), findsOneWidget);
    await tester.drag(find.text('Broadcast 2'), const Offset(0, -500));
    await tester.pumpAndSettle();

    expect(find.text('Broadcast 0'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
