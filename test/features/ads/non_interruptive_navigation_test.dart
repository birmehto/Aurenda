import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:airlit/core/di/providers.dart';
import 'package:airlit/core/navigation/playback_navigation.dart';
import 'package:airlit/core/utils/device_profile.dart';
import 'package:airlit/features/catalog/domain/entities/channel.dart';
import 'package:airlit/features/history/history_controller.dart';
import 'package:airlit/features/player/domain/playback_request.dart';

void main() {
  testWidgets('openChannel navigates immediately to the player', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    PlaybackRequest? opened;

      const channel = Channel(
        id: 'ch-1',
        name: 'News 24',
        categoryId: 'news',
        number: 1,
      );

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Consumer(
              builder: (context, ref, _) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () => openChannel(context, ref, channel, const [
                      channel,
                    ], label: 'News'),
                    child: const Text('Watch'),
                  ),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/player',
            builder: (_, state) {
              opened = state.extra as PlaybackRequest?;
              return const Scaffold(body: Center(child: Text('Player open')));
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          deviceProfileProvider.overrideWithValue(
            const DeviceProfile(platform: 'android'),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.tap(find.text('Watch'));
      await tester.pumpAndSettle();

      expect(find.text('Player open'), findsOneWidget);
      expect(opened?.queue, const [channel]);
      expect(container.read(historyProvider), ['ch-1']);
    },
  );
}
