import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../domain/ad_config.dart';
import 'ad_service.dart';

final adConfigProvider = Provider<AdConfig>((ref) => AdConfig.fromEnvironment);

final adServiceProvider = Provider<AdService>((ref) {
  final config = ref.watch(adConfigProvider);
  final service = AdService(config: config);
  ref.onDispose(service.dispose);
  return service;
});

/// Ads are only shown on phones and tablets. Android TV keeps its ten-foot
/// browsing experience ad-free, and desktop/web builds have no AdMob plugin.
final adsSupportedProvider = Provider<bool>((ref) {
  final profile = ref.watch(deviceProfileProvider);
  final config = ref.watch(adConfigProvider);
  return config.enabled && profile.isMobile && !profile.isTelevision;
});

/// True only when Google UMP requires a user-accessible entry point to
/// revisit ad privacy choices (e.g. EEA, UK, and certain US states).
final privacyOptionsRequiredProvider = FutureProvider.autoDispose<bool>((ref) {
  if (!ref.watch(adsSupportedProvider)) return false;
  return ref.watch(adServiceProvider).privacyOptionsRequired();
});

/// Tracks bottom banner placements collapsed by the viewer for the current
/// session so banners always stay polite and dismissible.
class DismissedBannerPlacementsController extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void dismiss(String placement) {
    if (state.contains(placement)) return;
    state = {...state, placement};
  }

  void restoreAll() {
    if (state.isEmpty) return;
    state = const {};
  }
}

final dismissedBannerPlacementsProvider =
    NotifierProvider<DismissedBannerPlacementsController, Set<String>>(
      DismissedBannerPlacementsController.new,
    );
