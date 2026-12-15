import 'package:flutter_test/flutter_test.dart';

import 'package:aurenda/core/utils/channel_names.dart';

void main() {
  group('cleanChannelName', () {
    test('strips bracketed and parenthesised quality tags', () {
      expect(cleanChannelName('Aastha (576p)'), 'Aastha');
      expect(
        cleanChannelName('Some Channel [HD] (1080p)'),
        'Some Channel [HD]',
      );
      expect(cleanChannelName('Sports 4K'), 'Sports');
    });

    test('strips platform notes providers attach', () {
      expect(cleanChannelName('3TV (1080p) [Geo-blocked]'), '3TV');
      expect(cleanChannelName('News [Not 24/7]'), 'News');
    });

    test('strips suffix quality words', () {
      expect(cleanChannelName('Star Plus - HD'), 'Star Plus');
    });

    test('keeps names that are only a suffix', () {
      expect(cleanChannelName('HD'), 'HD');
    });

    test('collapses the double spaces stripping leaves behind', () {
      expect(cleanChannelName('Channel  One  (720p)'), 'Channel One');
    });

    test('trims surrounding whitespace', () {
      expect(cleanChannelName('  BBC One  '), 'BBC One');
    });
  });

  group('cleanCategoryName', () {
    test('replaces provider placeholders with Other', () {
      for (final name in ['undefined', 'UNKNOWN', 'null', 'None', '  ']) {
        expect(cleanCategoryName(name), 'Other', reason: name);
      }
    });

    test('keeps real category names, trimmed', () {
      expect(cleanCategoryName('  Sports '), 'Sports');
      expect(cleanCategoryName('Movies'), 'Movies');
    });
  });
}
