import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:airlit/core/di/providers.dart';
import 'package:airlit/core/theme/app_theme.dart';
import 'package:airlit/features/catalog/domain/entities/catalog.dart';
import 'package:airlit/features/catalog/domain/entities/category.dart';
import 'package:airlit/features/catalog/domain/entities/channel.dart';
import 'package:airlit/features/catalog/presentation/widgets/channel_grid.dart';

void main() {
  testWidgets('inserts inlineAd after a full row in long channel grids', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final channels = List<Channel>.generate(
      12,
      (index) => Channel(
        id: 'ch-$index',
        name: 'Channel $index',
        categoryId: 'general',
        number: index + 1,
      ),
    );
    final catalog = Catalog(
      categories: const [
        Category(id: 'general', name: 'General', sortOrder: 0),
      ],
      channels: channels,
      byCategory: {'general': channels},
      session: const ProviderSession(
        providerName: 'Demo',
        kind: ProviderKind.demo,
        isDemo: true,
      ),
    );

    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: ChannelGrid(
              channels: channels,
              catalog: catalog,
              label: 'General',
              inlineAdAfterCount: 4,
              inlineAd: const SizedBox(
                key: ValueKey('inline-ad-slot'),
                height: 80,
                child: Text('Sponsored Slot'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('inline-ad-slot')), findsOneWidget);
    expect(find.text('Channel 0'), findsOneWidget);
    expect(find.text('Channel 5'), findsOneWidget);
  });

  testWidgets(
    'omits inlineAd slot when the channel list is shorter than threshold',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final channels = List<Channel>.generate(
        3,
        (index) => Channel(
          id: 'ch-$index',
          name: 'Short $index',
          categoryId: 'general',
          number: index + 1,
        ),
      );
      final catalog = Catalog(
        categories: const [
          Category(id: 'general', name: 'General', sortOrder: 0),
        ],
        channels: channels,
        byCategory: {'general': channels},
        session: const ProviderSession(
          providerName: 'Demo',
          kind: ProviderKind.demo,
          isDemo: true,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: Scaffold(
              body: ChannelGrid(
                channels: channels,
                catalog: catalog,
                label: 'General',
                inlineAdAfterCount: 8,
                inlineAd: const Text('Should not appear'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Should not appear'), findsNothing);
      expect(find.text('Short 0'), findsOneWidget);
    },
  );
}
