import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../domain/ad_config.dart';
import 'ad_service.dart';

final adServiceProvider = Provider<AdService>((ref) {
  final service = AdService();
  ref.onDispose(service.dispose);
  return service;
});

/// Ads are only shown on phones and tablets. Android TV keeps its ten-foot
/// browsing experience ad-free, and desktop/web builds have no AdMob plugin.
final adsSupportedProvider = Provider<bool>((ref) {
  final profile = ref.watch(deviceProfileProvider);
  return AdConfig.fromEnvironment.enabled &&
      profile.isMobile &&
      !profile.isTelevision;
});
