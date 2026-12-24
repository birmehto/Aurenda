import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:aurenda/core/utils/app_layout.dart';
import 'package:aurenda/core/utils/device_profile.dart';

void main() {
  group('AppLayout breakpoints', () {
    test('phones are compact and use the single-column gutter', () {
      const layout = AppLayout(Size(390, 844));
      expect(layout.isCompact, isTrue);
      expect(layout.isWide, isFalse);
      expect(layout.isTelevisionFriendly, isFalse);
      expect(layout.gutter, 16);
    });

    test('tablets keep the compact grid but a wider gutter', () {
      const layout = AppLayout(Size(834, 1112));
      expect(layout.isCompact, isFalse);
      expect(layout.isWide, isFalse);
      expect(layout.gutter, 32);
    });

    test('landscape tablets and desktops get the ten-foot layout', () {
      expect(const AppLayout(Size(1024, 768)).isTelevisionFriendly, isTrue);
      expect(const AppLayout(Size(1280, 800)).isWide, isTrue);
      expect(const AppLayout(Size(1600, 900)).gutter, 48);
    });

    test('a tall portrait tablet is not treated as a ten-foot layout', () {
      const layout = AppLayout(Size(900, 1600));
      expect(layout.isTelevisionFriendly, isFalse);
    });

    test('television adds overscan and larger metrics', () {
      const tv = AppLayout(Size(1920, 1080), isTelevision: true);
      expect(tv.isTelevisionFriendly, isTrue);
      expect(tv.topOverscan, 44);
      expect(tv.bottomOverscan, 40);
      expect(tv.scaled(10), greaterThan(10));
      expect(const AppLayout(Size(390, 844)).topOverscan, 0);
    });

    test('heroHeight follows the form factor', () {
      expect(const AppLayout(Size(390, 844)).heroHeight, 164);
      expect(
        const AppLayout(Size(1920, 1080), isTelevision: true).heroHeight,
        380,
      );
      // Landscape tablet keeps the ten-foot hero but never taller than the
      // short window can afford.
      expect(const AppLayout(Size(1024, 600)).heroHeight, 300);
      // A short desktop window gets the mid-size hero, not the ten-foot one.
      expect(const AppLayout(Size(900, 620)).heroHeight, 279);
    });

    test('gridColumnsFor finds the most columns that still fit', () {
      const layout = AppLayout(Size(390, 844));
      expect(layout.gridColumnsFor(360, 160), 2);
      expect(layout.gridColumnsFor(360, 400), 1);
      expect(layout.gridColumnsFor(1600, 160), 8);
    });
  });

  group('AppLayout.of', () {
    testWidgets('reads the size and television flag from context', (
      tester,
    ) async {
      late AppLayout resolved;
      await tester.pumpWidget(
        DeviceProfileScope(
          profile: const DeviceProfile(isTelevision: true, platform: 'android'),
          child: MediaQuery(
            data: const MediaQueryData(size: Size(1920, 1080)),
            child: Builder(
              builder: (context) {
                resolved = AppLayout.of(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      expect(resolved.isTelevision, isTrue);
      expect(resolved.topOverscan, 44);
    });

    testWidgets('falls back to a phone profile without the scope', (
      tester,
    ) async {
      late AppLayout resolved;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(390, 844)),
          child: Builder(
            builder: (context) {
              resolved = AppLayout.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(resolved.isTelevision, isFalse);
      expect(resolved.isCompact, isTrue);
    });
  });
}
