import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_info.dart';
import '../../../core/di/providers.dart';
import '../../../core/logging/app_log.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_animator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/app_layout.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/theme_palette_picker.dart';
import '../../ads/application/ad_providers.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/entities/catalog.dart';
import '../../favorites/favorites_controller.dart';
import '../../history/history_controller.dart';
import '../../search/application/search_history_controller.dart';
import '../../settings/domain/app_settings.dart';
import '../application/settings_controller.dart';
import 'widgets/settings_widgets.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const _logger = AppLogger('settings');

  Future<void> _refreshCatalog(BuildContext context, WidgetRef ref) async {
    _logger.info('Manual channel library refresh requested');
    final refreshed = await ref.read(catalogProvider.notifier).refresh();
    if (!context.mounted) return;
    _logger.info(
      refreshed
          ? 'Channel library refresh completed'
          : 'Channel library refresh failed',
    );
    _snack(
      context,
      refreshed
          ? 'Channel library refreshed'
          : 'Could not refresh the channel library',
    );
  }

  Future<void> _disconnect(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirmAction(
      context,
      title: 'Disconnect provider?',
      message: 'Your saved credentials will be removed from this device. You can reconnect at any time.',
      confirmLabel: 'Disconnect',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    _logger.info('Disconnecting the active provider');
    await ref.read(credentialsProvider.notifier).disconnect();
    if (!context.mounted) return;
    context.openConnect();
  }

  void _snack(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _playbackSection(WidgetRef ref, AppSettings settings) {
    final notifier = ref.read(settingsProvider.notifier);
    return SettingsSection(
      title: 'Playback',
      children: [
        SettingsToggle(
          title: 'Prefer HLS streams',
          subtitle:
              'Use adaptive HLS when the provider offers both HLS and MPEG-TS.',
          icon: Icons.hd_outlined,
          value: settings.preferHls,
          onChanged: notifier.setPreferHls,
        ),
        SettingsToggle(
          title: 'Keep the screen awake',
          subtitle: 'Prevents sleep and screensavers while watching.',
          icon: Icons.light_mode_outlined,
          value: settings.keepScreenAwake,
          onChanged: notifier.setKeepScreenAwake,
        ),
        SettingsToggle(
          title: 'Show channel numbers',
          subtitle: 'Display provider channel numbers on channel cards.',
          icon: Icons.tag_rounded,
          value: settings.showChannelNumbers,
          onChanged: notifier.setShowChannelNumbers,
        ),
      ],
    );
  }

  Widget _experienceSection(WidgetRef ref, AppSettings settings) {
    final notifier = ref.read(settingsProvider.notifier);
    return SettingsSection(
      title: 'Experience',
      children: [
        SettingsStackedTile(
          title: 'Accent theme',
          subtitle: 'Pick the accent used for focus, selection and signals across Airlit.',
          icon: Icons.palette_outlined,
          child: ThemePalettePicker(
            selected: settings.palette,
            showLabels: true,
            onSelected: notifier.setPalette,
          ),
        ),
        SettingsToggle(
          title: 'Reduce motion',
          subtitle: 'Stops the featured carousel and ambient animations.',
          icon: Icons.motion_photos_off_outlined,
          value: settings.reduceMotion,
          onChanged: notifier.setReduceMotion,
        ),
        SettingsStackedTile(
          title: 'Grid density',
          subtitle: 'How many channel cards fit on screen.',
          icon: Icons.grid_view_rounded,
          child: SettingsChipGroup<GridDensity>(
            values: GridDensity.values,
            selected: settings.gridDensity,
            labelFor: (value) =>
                value == GridDensity.comfortable ? 'Comfortable' : 'Compact',
            iconFor: (value) => value == GridDensity.comfortable
                ? Icons.grid_view_rounded
                : Icons.apps_rounded,
            onSelected: notifier.setGridDensity,
          ),
        ),
      ],
    );
  }

  Widget _dataSection(BuildContext context, WidgetRef ref) {
    return SettingsSection(
      title: 'Data',
      children: [
        SettingsTile(
          title: 'Clear watch history',
          subtitle: 'Removes the Continue watching shelf.',
          icon: Icons.history_rounded,
          onTap: () {
            ref.read(historyProvider.notifier).clear();
            _logger.info('Watch history cleared');
            _snack(context, 'Watch history cleared');
          },
        ),
        SettingsTile(
          title: 'Clear favourites',
          subtitle: 'Removes every saved channel on this device.',
          icon: Icons.favorite_border_rounded,
          onTap: () async {
            final confirmed = await confirmAction(
              context,
              title: 'Clear favourites?',
              message: 'All saved channels will be removed.',
              confirmLabel: 'Clear',
              destructive: true,
            );
            if (!confirmed || !context.mounted) return;
            ref.read(favoritesProvider.notifier).clear();
            _logger.info('Favourites cleared');
            _snack(context, 'Favourites cleared');
          },
        ),
        SettingsTile(
          title: 'Clear recent searches',
          subtitle: 'Removes the chips shown on the search screen.',
          icon: Icons.search_off_rounded,
          onTap: () {
            ref.read(searchHistoryProvider.notifier).clear();
            _logger.info('Recent searches cleared');
            _snack(context, 'Recent searches cleared');
          },
        ),
        SettingsTile(
          title: 'Clear cached images',
          subtitle: 'Frees memory and re-downloads channel logos.',
          icon: Icons.image_outlined,
          onTap: () {
            PaintingBinding.instance.imageCache.clear();
            PaintingBinding.instance.imageCache.clearLiveImages();
            _logger.info('Image cache cleared');
            _snack(context, 'Image cache cleared');
          },
        ),
      ],
    );
  }

  Widget _adsSection(BuildContext context, WidgetRef ref) {
    return SettingsSection(
      title: 'Ads',
      children: [
        SettingsTile(
          title: 'Ad privacy options',
          subtitle: 'Review your consent choices for Google AdMob ads.',
          icon: Icons.privacy_tip_outlined,
          onTap: () async {
            final shown = await ref
                .read(adServiceProvider)
                .showPrivacyOptionsForm();
            if (!context.mounted) return;
            _snack(
              context,
              shown
                  ? 'Ad privacy choices updated'
                  : 'No ad privacy options are required in your region.',
            );
          },
        ),
      ],
    );
  }

  Widget _supportSection(BuildContext context) {
    return SettingsSection(
      title: 'Support',
      children: [
        ListenableBuilder(
          listenable: AppLog.instance,
          builder: (context, _) {
            final log = AppLog.instance;
            final count = log.count;
            final errors = log.countOf(AppLogLevel.error);
            return SettingsTile(
              title: 'Diagnostics log',
              subtitle: count == 0
                  ? 'App events and errors, useful when reporting a problem.'
                  : '$count recent ${count == 1 ? 'event' : 'events'}'
                        '${errors > 0 ? '  •  $errors ${errors == 1 ? 'error' : 'errors'}' : ''}'
                        '  •  Tap to review or copy',
              icon: Icons.receipt_long_outlined,
              tint: errors > 0 ? AppColors.danger : null,
              trailing: count == 0
                  ? null
                  : _LogCountBadge(count: count, hasErrors: errors > 0),
              showChevron: true,
              onTap: () => context.openLogs(),
            );
          },
        ),
      ],
    );
  }

  Widget _aboutSection(
    BuildContext context, {
    required String versionLabel,
    required bool adsSupported,
    required String storageCopy,
    required String deviceSubtitle,
    required Uri? providerSite,
  }) {
    return SettingsSection(
      title: 'About',
      children: [
        SettingsTile(
          title: 'Airlit',
          subtitle: 'Version $versionLabel',
          icon: Icons.play_circle_outline_rounded,
        ),
        if (providerSite != null)
          SettingsTile(
            title: 'Provider website',
            subtitle: providerSite.host,
            icon: Icons.language_rounded,
            onTap: () =>
                launchUrl(providerSite, mode: LaunchMode.externalApplication),
          ),
        SettingsTile(
          title: 'Device profile',
          subtitle: deviceSubtitle,
          icon: Icons.devices_rounded,
        ),
        SettingsTile(
          title: 'Open source licences',
          subtitle: 'Packages that make this app possible.',
          icon: Icons.description_outlined,
          onTap: () => showLicensePage(
            context: context,
            applicationName: AppInfo.name,
            applicationVersion: AppInfo.version,
            applicationLegalese: 'Built with Flutter.',
          ),
        ),
        SettingsTile(
          title: 'Privacy',
          subtitle:
              '$storageCopy ${adsSupported ? 'Ads follow your AdMob consent choices.' : 'No ads are served on this layout.'}',
          icon: Icons.lock_outline_rounded,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = AppLayout.of(context);
    final settings = ref.watch(settingsProvider);
    final catalog = ref.watch(catalogProvider.select((state) => state.value));
    final refreshing = ref.watch(catalogRefreshingProvider);
    final credentials = ref.watch(
      credentialsProvider.select((state) => state.value),
    );
    final session = catalog?.session;
    final isDemo = session?.isDemo ?? credentials?.isDemo ?? false;
    final package = ref.watch(
      packageInfoProvider.select((state) => state.value),
    );
    final providerSite = ref.watch(providerSiteProvider);
    final profile = ref.watch(deviceProfileProvider);
    final adsSupported = ref.watch(adsSupportedProvider);
    final platformName = switch (profile.platform) {
      'android' => 'Android',
      'ios' => 'iOS',
      'macos' => 'macOS',
      'windows' => 'Windows',
      'linux' => 'Linux',
      'web' => 'Web',
      'fuchsia' => 'Fuchsia',
      _ => 'Device',
    };
    final deviceSubtitle =
        '${profile.isTelevision && profile.platform == 'android' ? 'Android TV' : platformName}'
        '  •  '
        '${profile.isTelevision
            ? 'ten-foot layout'
            : !profile.isMobile
            ? 'desktop layout'
            : profile.isTablet
            ? 'tablet layout'
            : 'phone layout'}';
    final storageCopy = switch (profile.platform) {
      'android' => 'Credentials stay in the Android keystore.',
      'ios' => 'Credentials stay in the iOS keychain.',
      _ => 'Credentials stay on this device.',
    };
    final versionLabel =
        '${package?.version ?? AppInfo.version} (${package?.buildNumber ?? AppInfo.buildNumber})';

    final playback = _playbackSection(ref, settings);
    final experience = _experienceSection(ref, settings);
    final data = _dataSection(context, ref);
    final ads = adsSupported ? _adsSection(context, ref) : null;
    final support = _supportSection(context);
    final about = _aboutSection(
      context,
      versionLabel: versionLabel,
      adsSupported: adsSupported,
      storageCopy: storageCopy,
      deviceSubtitle: deviceSubtitle,
      providerSite: providerSite,
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final twoColumn = constraints.maxWidth >= 1040;
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: twoColumn ? 1200 : 920),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    layout.gutter,
                    Space.md,
                    layout.gutter,
                    Space.huge,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const PageHeader(
                        title: 'Settings',
                        subtitle: 'Provider, playback and device preferences.',
                        padding: EdgeInsets.only(bottom: Space.xl),
                      ).appFadeIn(),
                      _ProviderCard(
                        session: session,
                        kindLabel: credentials?.kind.label ?? 'IPTV',
                        host: credentials?.displayHost ?? '',
                        maskedUser: credentials?.maskedUsername ?? '',
                        isDemo: isDemo,
                        refreshing: refreshing,
                        onRefresh: () => _refreshCatalog(context, ref),
                        onChange: () => context.openConnect(),
                        onDisconnect: isDemo
                            ? null
                            : () => _disconnect(context, ref),
                      ).appFadeSlide(delay: const Duration(milliseconds: 40)),
                      const SizedBox(height: Space.xxl),
                      if (twoColumn)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [playback, experience],
                              ),
                            ),
                            const SizedBox(width: Space.xl),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [data, ?ads, support, about],
                              ),
                            ),
                          ],
                        )
                      else ...[
                        playback,
                        experience,
                        data,
                        ?ads,
                        support,
                        about,
                      ],
                      const SizedBox(height: Space.sm),
                      const _SettingsFooter(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SettingsFooter extends StatelessWidget {
  const _SettingsFooter();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const BrandMark(size: 24),
        const SizedBox(height: 8),
        Text(
          AppInfo.tagline,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textFaint),
        ),
      ],
    );
  }
}

class _LogCountBadge extends StatelessWidget {
  const _LogCountBadge({required this.count, required this.hasErrors});

  final int count;
  final bool hasErrors;

  @override
  Widget build(BuildContext context) {
    final color = hasErrors
        ? AppColors.danger
        : AppPaletteTheme.of(context).primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.5),
                  blurRadius: 7,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProviderCard extends StatelessWidget {
  const _ProviderCard({
    required this.session,
    required this.kindLabel,
    required this.host,
    required this.maskedUser,
    required this.isDemo,
    required this.refreshing,
    required this.onRefresh,
    required this.onChange,
    required this.onDisconnect,
  });

  final ProviderSession? session;
  final String kindLabel;
  final String host;
  final String maskedUser;
  final bool isDemo;
  final bool refreshing;
  final VoidCallback onRefresh;
  final VoidCallback onChange;
  final VoidCallback? onDisconnect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPaletteTheme.of(context);
    final active = session?.isActive ?? false;
    final expires = session?.expiresAt;
    final expiresLabel = expires == null
        ? '—'
        : DateFormat.yMMMd().format(expires);
    final connections = session == null
        ? '—'
        : '${session!.activeConnections ?? 0} of ${session!.maxConnections ?? '—'}';
    final subtitle = isDemo
        ? 'Explore the full experience with public test streams.'
        : host == 'iptv-org.github.io'
        ? 'Public library  •  iptv-org'
        : '$kindLabel  •  ${host.isEmpty ? 'No server' : host}';

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 480;
        final refreshButton = AppButton(
          label: refreshing ? 'Refreshing…' : 'Refresh library',
          icon: Icons.refresh_rounded,
          expanded: compact,
          onPressed: refreshing ? null : onRefresh,
        );
        final changeButton = AppButton(
          label: 'Change connection',
          icon: Icons.swap_horiz_rounded,
          primary: false,
          expanded: compact,
          onPressed: onChange,
        );
        final disconnectButton = onDisconnect == null
            ? null
            : AppButton(
                label: 'Disconnect',
                icon: Icons.logout_rounded,
                primary: false,
                destructive: true,
                expanded: compact,
                onPressed: onDisconnect,
              );

        return Container(
          padding: EdgeInsets.all(compact ? 20 : Space.xl),
          decoration: BoxDecoration(
            gradient: AppColors.panelGradientRaised,
            borderRadius: BorderRadius.circular(Radii.xl),
            border: Border.all(color: AppColors.borderStrong),
            boxShadow: const [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 34,
                offset: Offset(0, 16),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: palette.buttonGradient,
                      borderRadius: BorderRadius.circular(Radii.md),
                      boxShadow: [
                        BoxShadow(
                          color: palette.button.withValues(alpha: 0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Icon(
                      isDemo ? Icons.science_outlined : Icons.dns_outlined,
                      color: palette.onButton,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                session?.providerName ??
                                    (isDemo ? 'Demo library' : 'Not connected'),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontSize: 19,
                                  height: 1.22,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _ProviderStatusBadge(
                              isDemo: isDemo,
                              active: active,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12.5,
                            height: 1.42,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (!isDemo &&
                  (maskedUser.isNotEmpty ||
                      expires != null ||
                      session?.maxConnections != null)) ...[
                const SizedBox(height: Space.lg),
                _ProviderMetaStrip(
                  account: maskedUser.isEmpty ? '—' : maskedUser,
                  expires: expiresLabel,
                  connections: connections,
                ),
              ],
              const SizedBox(height: Space.lg),
              if (compact)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    refreshButton,
                    const SizedBox(height: 10),
                    changeButton,
                    if (disconnectButton != null) ...[
                      const SizedBox(height: 10),
                      disconnectButton,
                    ],
                  ],
                )
              else
                Row(
                  children: [
                    refreshButton,
                    const SizedBox(width: 10),
                    changeButton,
                    if (disconnectButton != null) ...[
                      const Spacer(),
                      disconnectButton,
                    ],
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ProviderStatusBadge extends StatelessWidget {
  const _ProviderStatusBadge({required this.isDemo, required this.active});

  final bool isDemo;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final palette = AppPaletteTheme.of(context);
    final color = isDemo
        ? palette.primary
        : active
        ? AppColors.success
        : AppColors.danger;
    final label = isDemo ? 'Demo' : (active ? 'Active' : 'Check');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.65),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProviderMetaStrip extends StatelessWidget {
  const _ProviderMetaStrip({
    required this.account,
    required this.expires,
    required this.connections,
  });

  final String account;
  final String expires;
  final String connections;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Wrap(
        spacing: Space.md,
        runSpacing: Space.md,
        children: [
          _ProviderMeta(label: 'Account', value: account),
          _ProviderMeta(label: 'Expires', value: expires),
          _ProviderMeta(label: 'Connections', value: connections),
        ],
      ),
    );
  }
}

class _ProviderMeta extends StatelessWidget {
  const _ProviderMeta({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
            height: 1.2,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            height: 1.25,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

extension ProviderKindLabel on ProviderKind {
  String get label => switch (this) {
    ProviderKind.xtream => 'Xtream Codes',
    ProviderKind.m3u => 'M3U playlist',
    ProviderKind.demo => 'Demo library',
  };
}
