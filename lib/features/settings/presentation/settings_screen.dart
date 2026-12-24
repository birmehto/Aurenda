import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_info.dart';
import '../../../core/di/providers.dart';
import '../../../core/logging/app_log.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/theme/app_animator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/app_layout.dart';
import '../../../core/widgets/focusable_card.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/theme_palette_picker.dart';
import '../../ads/application/ad_providers.dart';
import '../../catalog/domain/entities/catalog.dart';
import '../../settings/domain/app_settings.dart';
import 'widgets/settings_widgets.dart';
import '../../../core/routes/app_routes.dart';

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          refreshed
              ? 'Channel library refreshed'
              : 'Could not refresh the channel library',
        ),
      ),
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = AppLayout.of(context);
    final settings = ref.watch(settingsProvider);
    final catalog = ref.watch(catalogProvider).value;
    final refreshing = ref.watch(catalogRefreshingProvider);
    final credentials = ref.watch(credentialsProvider).value;
    final session = catalog?.session;
    final isDemo = session?.isDemo ?? credentials?.isDemo ?? false;
    final package = ref.watch(packageInfoProvider).value;
    final providerSite = ref.watch(providerSiteProvider);
    final profile = ref.watch(deviceProfileProvider);
    final adsSupported = ref.watch(adsSupportedProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                layout.gutter,
                Space.md,
                layout.gutter,
                Space.huge,
              ),
              children: [
                const PageHeader(
                  title: 'Settings',
                  subtitle: 'Provider, playback and device preferences.',
                  padding: EdgeInsets.only(bottom: Space.xl),
                ).appFadeIn(),
                _ProviderCard(
                  session: session,
                  host: credentials?.displayHost ?? '',
                  maskedUser: credentials?.maskedUsername ?? '',
                  isDemo: isDemo,
                  refreshing: refreshing,
                  onRefresh: () => _refreshCatalog(context, ref),
                  onChange: () => context.openConnect(),
                  onUseDemo: null,
                  onDisconnect: isDemo ? null : () => _disconnect(context, ref),
                ).appFadeSlide(delay: const Duration(milliseconds: 40)),
                const SizedBox(height: Space.xxl),
                SettingsSection(
                  title: 'Playback',
                  children: [
                    SettingsToggle(
                      title: 'Prefer HLS streams',
                      subtitle: 'Use adaptive HLS when the provider offers both HLS and MPEG-TS.',
                      icon: Icons.hd_outlined,
                      value: settings.preferHls,
                      onChanged: ref
                          .read(settingsProvider.notifier)
                          .setPreferHls,
                    ),
                    SettingsToggle(
                      title: 'Keep the screen awake',
                      subtitle:
                          'Prevents sleep and screensavers while watching.',
                      icon: Icons.light_mode_outlined,
                      value: settings.keepScreenAwake,
                      onChanged: ref
                          .read(settingsProvider.notifier)
                          .setKeepScreenAwake,
                    ),
                    SettingsToggle(
                      title: 'Show channel numbers',
                      subtitle: 'Display provider channel numbers on cards.',
                      icon: Icons.tag_rounded,
                      value: settings.showChannelNumbers,
                      onChanged: ref
                          .read(settingsProvider.notifier)
                          .setShowChannelNumbers,
                    ),
                  ],
                ),
                SettingsSection(
                  title: 'Experience',
                  children: [
                    SettingsStackedTile(
                      title: 'Accent theme',
                      subtitle: 'Choose the highlight color used across Aurenda (${settings.palette.label}).',
                      icon: Icons.palette_outlined,
                      child: ThemePalettePicker(
                        selected: settings.palette,
                        onSelected: ref
                            .read(settingsProvider.notifier)
                            .setPalette,
                      ),
                    ),
                    SettingsToggle(
                      title: 'Reduce motion',
                      subtitle: 'Stops the featured carousel and parallax animations.',
                      icon: Icons.motion_photos_off_outlined,
                      value: settings.reduceMotion,
                      onChanged: ref
                          .read(settingsProvider.notifier)
                          .setReduceMotion,
                    ),
                    SettingsStackedTile(
                      title: 'Grid density',
                      subtitle: 'How many channel cards fit on screen.',
                      icon: Icons.grid_view_rounded,
                      child: SettingsChipGroup<GridDensity>(
                        values: GridDensity.values,
                        selected: settings.gridDensity,
                        labelFor: (value) => value == GridDensity.comfortable
                            ? 'Comfortable'
                            : 'Compact',
                        onSelected: ref
                            .read(settingsProvider.notifier)
                            .setGridDensity,
                      ),
                    ),
                  ],
                ),
                SettingsSection(
                  title: 'Data',
                  children: [
                    SettingsTile(
                      title: 'Clear watch history',
                      subtitle: 'Removes the Continue watching shelf.',
                      icon: Icons.history_rounded,
                      onTap: () async {
                        ref.read(historyProvider.notifier).clear();
                        _logger.info('Watch history cleared');
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Watch history cleared'),
                          ),
                        );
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
                      },
                    ),
                    SettingsTile(
                      title: 'Refresh channel library',
                      subtitle: 'Re-fetch categories and channels from your provider.',
                      icon: Icons.refresh_rounded,
                      onTap: refreshing
                          ? null
                          : () => _refreshCatalog(context, ref),
                      trailing: refreshing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : null,
                    ),
                    SettingsTile(
                      title: 'Clear recent searches',
                      subtitle: 'Removes the chips shown on the search screen.',
                      icon: Icons.search_off_rounded,
                      onTap: () {
                        ref.read(searchHistoryProvider.notifier).clear();
                        _logger.info('Recent searches cleared');
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Recent searches cleared'),
                          ),
                        );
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
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Image cache cleared')),
                        );
                      },
                    ),
                  ],
                ),
                if (adsSupported) ...[
                  SettingsSection(
                    title: 'Ads',
                    children: [
                      SettingsTile(
                        title: 'Ad privacy options',
                        subtitle:
                            'Review your consent choices for Google AdMob ads.',
                        icon: Icons.privacy_tip_outlined,
                        onTap: () async {
                          final shown = await ref
                              .read(adServiceProvider)
                              .showPrivacyOptionsForm();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                shown ? 'Ad privacy choices updated' : 'No ad privacy options are required in your region.',
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
                SettingsSection(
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
                              : _LogCountBadge(
                                  count: count,
                                  hasErrors: errors > 0,
                                ),
                          onTap: () => context.openLogs(),
                        );
                      },
                    ),
                  ],
                ),
                SettingsSection(
                  title: 'About',
                  children: [
                    SettingsTile(
                      title: 'Aurenda',
                      subtitle:
                          'Version ${package?.version ?? AppInfo.version} (${package?.buildNumber ?? AppInfo.buildNumber})',
                      icon: Icons.play_circle_outline_rounded,
                    ),
                    if (providerSite != null)
                      SettingsTile(
                        title: 'Provider website',
                        subtitle: providerSite.host,
                        icon: Icons.open_in_new_rounded,
                        onTap: () => launchUrl(
                          providerSite,
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                    SettingsTile(
                      title: 'Device profile',
                      subtitle: profile.isTelevision
                          ? 'Android TV  •  ten-foot layout'
                          : '${profile.platform == 'android' ? 'Android' : profile.platform}  •  ${profile.isTablet ? 'tablet' : 'phone'} layout',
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
                      subtitle: 'Credentials stay in the Android keystore. Ads are served by Google AdMob under your consent choices.',
                      icon: Icons.lock_outline_rounded,
                    ),
                  ],
                ),
                Center(
                  child: Text(
                    AppInfo.tagline,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.textFaint),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
    required this.host,
    required this.maskedUser,
    required this.isDemo,
    required this.refreshing,
    required this.onRefresh,
    required this.onChange,
    required this.onUseDemo,
    required this.onDisconnect,
  });

  final ProviderSession? session;
  final String host;
  final String maskedUser;
  final bool isDemo;
  final bool refreshing;
  final VoidCallback onRefresh;
  final VoidCallback onChange;
  final VoidCallback? onUseDemo;
  final VoidCallback? onDisconnect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = session?.isActive ?? false;
    final expires = session?.expiresAt;
    final expiresLabel = expires == null
        ? 'No expiry reported'
        : DateFormat.yMMMd().format(expires);

    return Container(
      padding: const EdgeInsets.all(Space.xl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B1F27), Color(0xFF101318)],
        ),
        borderRadius: BorderRadius.circular(Radii.xl),
        border: Border.all(color: AppColors.borderStrong),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D000000),
            blurRadius: 28,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: AppColors.chipIdle,
                  borderRadius: BorderRadius.circular(Radii.md),
                  border: Border.all(color: AppColors.border),
                ),
                child: Icon(
                  isDemo ? Icons.science_outlined : Icons.dns_outlined,
                  color: AppColors.textSecondary,
                  size: 19,
                ),
              ),
              const SizedBox(width: Space.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            session?.providerName ??
                                (isDemo ? 'Demo library' : 'Not connected'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.headlineSmall,
                          ),
                        ),
                        if (isDemo) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceHigh,
                              borderRadius: BorderRadius.circular(Radii.sm),
                              border: null,
                            ),
                            child: Text(
                              'Demo',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isDemo
                          ? 'Explore the full experience with public test streams.'
                          : host == 'iptv-org.github.io'
                          ? 'Public library  •  iptv-org'
                          : '${session?.kind.label ?? 'IPTV'}  •  ${host.isEmpty ? 'No server' : host}',
                      style: theme.textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (!isDemo)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(Radii.pill),
                    border: Border.all(
                      color: (active ? AppColors.success : AppColors.danger)
                          .withValues(alpha: 0.22),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: active ? AppColors.success : AppColors.danger,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color:
                                  (active
                                          ? AppColors.success
                                          : AppColors.danger)
                                      .withValues(alpha: 0.65),
                              blurRadius: 9,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        active ? 'Active' : 'Check',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: active ? AppColors.success : AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (!isDemo) ...[
            const SizedBox(height: Space.lg),
            Wrap(
              spacing: Space.xl,
              runSpacing: Space.md,
              children: [
                _Meta(
                  label: 'Account',
                  value: maskedUser.isEmpty ? '—' : maskedUser,
                ),
                _Meta(label: 'Expires', value: expiresLabel),
                _Meta(
                  label: 'Connections',
                  value: session == null
                      ? '—'
                      : '${session!.activeConnections ?? 0} of ${session!.maxConnections ?? '—'}',
                ),
              ],
            ),
          ],
          const SizedBox(height: Space.xl),
          Wrap(
            spacing: Space.md,
            runSpacing: Space.md,
            children: [
              _SmallAction(
                label: refreshing ? 'Refreshing…' : 'Refresh library',
                icon: Icons.refresh_rounded,
                onPressed: refreshing ? null : onRefresh,
              ),
              _SmallAction(
                label: 'Change connection',
                icon: Icons.swap_horiz_rounded,
                onPressed: onChange,
              ),
              if (onDisconnect != null)
                _SmallAction(
                  label: 'Disconnect',
                  icon: Icons.logout_rounded,
                  onPressed: onDisconnect,
                  destructive: true,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 3),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(color: AppColors.textPrimary),
        ),
      ],
    );
  }
}

class _SmallAction extends StatelessWidget {
  const _SmallAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? AppColors.danger : AppColors.textPrimary;
    return FocusableCard(
      onSelect: onPressed,
      borderRadius: Radii.sm,
      scale: 1.03,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(Radii.sm),
          border: Border.all(
            color: destructive
                ? AppColors.danger.withValues(alpha: 0.4)
                : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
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
