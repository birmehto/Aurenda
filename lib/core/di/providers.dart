import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../storage/app_preferences.dart';
import '../storage/secure_credential_store.dart';
import '../utils/device_profile.dart';

/// Overridden in `main()` after `SharedPreferences` is loaded, so the first
/// frame already has local state and there is no read-after-build flash.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) =>
      throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

final appPreferencesProvider = Provider<AppPreferences>(
  (ref) => AppPreferences(ref.watch(sharedPreferencesProvider)),
);

final secureStoreProvider = Provider<SecureCredentialStore>(
  (ref) => SecureCredentialStore(),
);

final deviceProfileProvider = Provider<DeviceProfile>(
  (ref) => const DeviceProfile(),
);

final packageInfoProvider = FutureProvider<PackageInfo>(
  (ref) => PackageInfo.fromPlatform(),
);
