import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aurenda/core/di/providers.dart';
import 'package:aurenda/core/logging/app_log.dart';
import 'package:aurenda/core/logging/app_logger.dart';
import 'package:aurenda/core/theme/app_theme.dart';
import 'package:aurenda/features/settings/presentation/logs/log_viewer_screen.dart';

void main() {
  setUp(() {
    AppLog.instance.clear();
  });

  tearDown(() {
    AppLog.instance.clear();
  });

  Future<void> pumpViewer(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const LogViewerScreen(),
        ),
      ),
    );
    // The ambient backdrop animates forever, so never pumpAndSettle here.
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('lists entries newest first and filters by level', (
    tester,
  ) async {
    const logger = AppLogger('test');
    logger.info('Library loaded');
    logger.warn('Stream unavailable');
    logger.error('Playback failed');

    await pumpViewer(tester);

    expect(find.text('Playback failed'), findsOneWidget);
    expect(find.text('Stream unavailable'), findsOneWidget);
    expect(find.text('Library loaded'), findsOneWidget);

    await tester.tap(find.text('Errors'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Playback failed'), findsOneWidget);
    expect(find.text('Stream unavailable'), findsNothing);
    expect(find.text('Library loaded'), findsNothing);
  });

  testWidgets('clears the log after confirmation', (tester) async {
    const AppLogger('test').info('Something happened');
    await pumpViewer(tester);

    await tester.tap(find.text('Clear'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Clear the log?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Clear'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('No events yet'), findsOneWidget);
    expect(AppLog.instance.isEmpty, isTrue);
  });
}
