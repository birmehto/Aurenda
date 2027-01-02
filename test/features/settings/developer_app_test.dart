import 'package:flutter_test/flutter_test.dart';

import 'package:airlit/features/settings/domain/developer_app.dart';

void main() {
  test('filters out current package and non-live apps, sorted by sortOrder', () {
    final json = <String, dynamic>{
      'developer': {
        'name': 'Bir Mehto',
        'playStoreUrl':
            'https://play.google.com/store/apps/dev?id=7512428582310892398',
      },
      'apps': [
        {
          'id': 'later',
          'name': 'Later App',
          'packageName': 'com.bir.later',
          'tagline': 'Second live app',
          'category': 'Tools',
          'iconUrl': 'https://example.com/later.png',
          'playStoreUrl':
              'https://play.google.com/store/apps/details?id=com.bir.later',
          'status': 'live',
          'sortOrder': 5,
        },
        {
          'id': 'airlit',
          'name': 'Airlit',
          'packageName': 'com.bir.airlit',
          'tagline': 'Self',
          'category': 'Video Players',
          'iconUrl': 'https://example.com/airlit.png',
          'playStoreUrl':
              'https://play.google.com/store/apps/details?id=com.bir.airlit',
          'status': 'live',
          'sortOrder': 0,
        },
        {
          'id': 'promptlo',
          'name': 'Promptlo',
          'packageName': 'com.promptlo.app',
          'tagline': 'Coming soon',
          'category': 'Productivity',
          'iconUrl': 'https://example.com/promptlo.png',
          'playStoreUrl':
              'https://play.google.com/store/apps/details?id=com.promptlo.app',
          'status': 'coming_soon',
          'sortOrder': 2,
        },
        {
          'id': 'freedium',
          'name': 'Freedium: Medium Reader',
          'packageName': 'com.bir.freedium',
          'tagline': 'Read Medium stories offline.',
          'category': 'Books & Reference',
          'iconUrl': 'https://example.com/freedium.png',
          'playStoreUrl':
              'https://play.google.com/store/apps/details?id=com.bir.freedium',
          'status': 'live',
          'sortOrder': 1,
        },
        {'invalid': true},
      ],
    };

    final catalog = MyAppsCatalog.parse(json, excludePackage: 'com.bir.airlit');
    expect(catalog.developerName, 'Bir Mehto');
    expect(catalog.apps.map((a) => a.packageName), [
      'com.bir.freedium',
      'com.bir.later',
    ]);
  });
}
