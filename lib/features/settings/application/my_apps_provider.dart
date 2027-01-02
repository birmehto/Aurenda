import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../data/my_apps_repository.dart';
import '../domain/developer_app.dart';

final myAppsRepositoryProvider = Provider<MyAppsRepository>((ref) {
  return MyAppsRepository(preferences: ref.watch(sharedPreferencesProvider));
});

final myAppsProvider = FutureProvider<MyAppsCatalog?>((ref) async {
  return ref.watch(myAppsRepositoryProvider).load();
});
