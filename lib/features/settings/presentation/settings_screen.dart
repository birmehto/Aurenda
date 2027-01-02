import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_env.dart';
import '../../../core/config/app_info.dart';
import '../../../core/di/providers.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/app_layout.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/theme_palette_picker.dart';
import '../../ads/application/ad_providers.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/entities/catalog.dart';
import '../../favorites/favorites_controller.dart';
import '../../history/history_controller.dart';
import '../../search/application/search_history_controller.dart';
import '../application/settings_controller.dart';
import '../domain/app_settings.dart';
import 'widgets/more_apps_section.dart';
import 'widgets/settings_widgets.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _refreshCatalog(BuildContext context, WidgetRef ref) async {
    final refreshed = await ref.read(catalogProvider.notifier).refresh();
    if (!context.mounted) return;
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
          subtitle: 'Use adaptive HLS when both HLS and MPEG-TS are available.',
          icon: Icons.hd_outlined,
          value: settings.preferHls,
          onChanged: notifier.setPreferHls,
        ),
        SettingsToggle(
          title: 'Keep screen awake',
          subtitle: 'Prevent sleep while watching live TV.',
          icon: Icons.light_mode_outlined,
          value: settings.keepScreenAwake,
          onChanged: notifier.setKeepScreenAwake,
        ),
        SettingsToggle(
          title: 'Show channel numbers',
          subtitle: 'Display provider numbers beside channel names.',
          icon: Icons.tag_rounded,
          value: settings.showChannelNumbers,
          onChanged: notifier.setShowChannelNumbers,
        ),
      ],
    );
  }

  Widget _appearanceSection(WidgetRef ref, AppSettings settings) {
    final notifier = ref.read(settingsProvider.notifier);
    return SettingsSection(
      title: 'Appearance',
      children: [
        SettingsStackedTile(
          title: 'Theme mode',
          subtitle:
              'Video playback always stays black for comfortable viewing.',
          icon: Icons.contrast_rounded,
          child: SettingsChipGroup<AppThemeMode>(
            values: AppThemeMode.values,
            selected: settings.themeMode,
            labelFor: (mode) => switch (mode) {
              AppThemeMode.dark => 'Dark',
              AppThemeMode.light => 'Light',
              AppThemeMode.system => 'System',
            },
            iconFor: (mode) => switch (mode) {
              AppThemeMode.dark => Icons.dark_mode_outlined,
              AppThemeMode.light => Icons.light_mode_outlined,
              AppThemeMode.system => Icons.brightness_auto_outlined,
            },
            onSelected: notifier.setThemeMode,
          ),
        ),
        SettingsStackedTile(
          title: 'Accent color',
          subtitle: 'Used for primary actions, focus outlines, and selection.',
          icon: Icons.palette_outlined,
          child: ThemePalettePicker(
            selected: settings.palette,
            showLabels: true,
            onSelected: notifier.setPalette,
          ),
        ),
        SettingsStackedTile(
          title: 'Channel view',
          subtitle: 'Auto uses rows on phones and grids on wide screens.',
          icon: Icons.view_list_rounded,
          child: SettingsChipGroup<LiveViewMode>(
            values: LiveViewMode.values,
            selected: settings.liveViewMode,
            labelFor: (mode) => switch (mode) {
              LiveViewMode.auto => 'Auto',
              LiveViewMode.list => 'List',
              LiveViewMode.grid => 'Grid',
            },
            onSelected: notifier.setLiveViewMode,
          ),
        ),
        SettingsStackedTile(
          title: 'Grid density',
          subtitle: 'Controls card size when browsing in grid view.',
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
        SettingsToggle(
          title: 'Reduce motion',
          subtitle: 'Disable view transitions and carousel sliding.',
          icon: Icons.motion_photos_off_outlined,
          value: settings.reduceMotion,
          onChanged: notifier.setReduceMotion,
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
            _snack(context, 'Watch history cleared');
          },
        ),
        SettingsTile(
          title: 'Clear saved channels',
          subtitle: 'Removes every saved channel on this device.',
          icon: Icons.favorite_border_rounded,
          onTap: () async {
            final confirmed = await confirmAction(
              context,
              title: 'Clear saved channels?',
              message: 'All saved channels will be removed from this device.',
              confirmLabel: 'Clear',
              destructive: true,
            );
            if (!confirmed || !context.mounted) return;
            ref.read(favoritesProvider.notifier).clear();
            _snack(context, 'Saved channels cleared');
          },
        ),
        SettingsTile(
          title: 'Clear recent searches',
          subtitle: 'Removes recent search suggestions.',
          icon: Icons.search_off_rounded,
          onTap: () {
            ref.read(searchHistoryProvider.notifier).clear();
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
            _snack(context, 'Image cache cleared');
          },
        ),
      ],
    );
  }

  Widget _aboutSection(
    BuildContext context,
    WidgetRef ref, {
    required String versionLabel,
    required bool adsSupported,
    required bool showAdPrivacyOptions,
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
          icon: Icons.info_outline_rounded,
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
          subtitle: 'Third-party packages used by Airlit.',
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
          onTap: _privacyPolicyUri == null
              ? null
              : () => launchUrl(
                  _privacyPolicyUri!,
                  mode: LaunchMode.externalApplication,
                ),
        ),
        if (showAdPrivacyOptions)
          SettingsTile(
            title: 'Ad privacy choices',
            subtitle: 'Review or update your ad consent preferences.',
            icon: Icons.tune_rounded,
            onTap: () => ref.read(adServiceProvider).showPrivacyOptionsForm(),
          ),
        const SettingsTile(
          title: 'Disclaimer',
          subtitle:
              'Airlit is a media player only. It does not host, provide, or distribute any TV channels, playlists, or subscriptions.',
          icon: Icons.gavel_outlined,
        ),
      ],
    );
  }

  static final Uri? _privacyPolicyUri = () {
    final raw = AppEnv.privacyPolicyUrl.trim();
    if (raw.isEmpty) return null;
    final parsed = Uri.tryParse(raw);
    if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty) return null;
    return parsed;
  }();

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
    final showAdPrivacyOptions =
        adsSupported &&
        (ref.watch(privacyOptionsRequiredProvider).value ?? false);
    final platformName = switch (profile.platform) {
      'android' => 'Android',
      'macos' => 'macOS',
      'windows' => 'Windows',
      'linux' => 'Linux',
      'web' => 'Web',
      'fuchsia' => 'Fuchsia',
      _ => 'Device',
    };
    final deviceSubtitle =
        '${profile.isTelevision && profile.platform == 'android' ? 'Android TV' : platformName}'
        ' · '
        '${profile.isTelevision
            ? 'ten-foot layout'
            : !profile.isMobile
            ? 'desktop layout'
            : profile.isTablet
            ? 'tablet layout'
            : 'phone layout'}';
    final storageCopy = switch (profile.platform) {
      'android' => 'Credentials stay in the Android keystore.',
      _ => 'Credentials stay on this device.',
    };
    final versionLabel =
        '${package?.version ?? AppInfo.version} (${package?.buildNumber ?? AppInfo.buildNumber})';

    final playback = _playbackSection(ref, settings);
    final appearance = _appearanceSection(ref, settings);
    final data = _dataSection(context, ref);
    final about = _aboutSection(
      context,
      ref,
      versionLabel: versionLabel,
      adsSupported: adsSupported,
      showAdPrivacyOptions: showAdPrivacyOptions,
      storageCopy: storageCopy,
      deviceSubtitle: deviceSubtitle,
      providerSite: providerSite,
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final twoColumn = constraints.maxWidth >= 960;
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: twoColumn ? 1120 : 800),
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
                        padding: EdgeInsets.only(bottom: Space.lg),
                      ),
                      _ProviderPanel(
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
                      ),
                      const SizedBox(height: Space.xxl),
                      if (twoColumn)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [playback, appearance],
                              ),
                            ),
                            const SizedBox(width: Space.xl),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  data,
                                  about,
                                  const MoreAppsSection(),
                                ],
                              ),
                            ),
                          ],
                        )
                      else ...[
                        playback,
                        appearance,
                        data,
                        about,
                        const MoreAppsSection(),
                      ],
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

class _ProviderPanel extends StatelessWidget {
  const _ProviderPanel({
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
    final colors = context.colors;
    final active = session?.isActive ?? false;
    final statusColor = isDemo
        ? context.accentColor
        : (active ? colors.success : colors.danger);
    final statusLabel = isDemo ? 'Demo' : (active ? 'Active' : 'Check');
    final expires = session?.expiresAt;
    final expiresLabel = expires == null
        ? '—'
        : DateFormat.yMMMd().format(expires);
    final connections = session == null
        ? '—'
        : '${session!.activeConnections ?? 0} of ${session!.maxConnections ?? '—'}';
    final subtitle = isDemo
        ? 'Public test streams'
        : '$kindLabel · ${host.isEmpty ? 'No server' : host}';
    final hasMeta =
        !isDemo &&
        (maskedUser.isNotEmpty ||
            expires != null ||
            session?.maxConnections != null);

    final statusBg = statusColor.withValues(alpha: 0.14);

    return Container(
      padding: const EdgeInsets.all(Space.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(Radii.lg),
        boxShadow: context.brightness == Brightness.dark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(Radii.md),
                ),
                child: Icon(
                  isDemo
                      ? Icons.play_circle_outline_rounded
                      : kindLabel == 'M3U playlist'
                      ? Icons.playlist_play_rounded
                      : Icons.dns_outlined,
                  size: 21,
                  color: context.accentColor,
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session?.providerName ??
                          (isDemo ? 'Demo library' : 'Not connected'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.sm,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      statusLabel,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasMeta) ...[
            const SizedBox(height: Space.md),
            Divider(height: 1, color: colors.border),
            const SizedBox(height: Space.md),
            Wrap(
              spacing: Space.xl,
              runSpacing: Space.sm,
              children: [
                _MetaCell(
                  label: 'ACCOUNT',
                  value: maskedUser.isEmpty ? '—' : maskedUser,
                ),
                _MetaCell(label: 'EXPIRES', value: expiresLabel),
                _MetaCell(label: 'CONNECTIONS', value: connections),
              ],
            ),
          ],
          const SizedBox(height: Space.lg),
          AppButton(
            label: refreshing ? 'Refreshing…' : 'Refresh library',
            icon: Icons.refresh_rounded,
            expanded: true,
            onPressed: refreshing ? null : onRefresh,
          ),
          const SizedBox(height: Space.sm),
          LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(1);
              final stackActions =
                  onDisconnect != null &&
                  (constraints.maxWidth < 300 || textScale >= 1.25);
              if (onDisconnect == null) {
                return AppButton(
                  label: 'Change connection',
                  primary: false,
                  expanded: true,
                  onPressed: onChange,
                );
              }
              if (stackActions) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppButton(
                      label: 'Change connection',
                      primary: false,
                      expanded: true,
                      onPressed: onChange,
                    ),
                    const SizedBox(height: Space.xs),
                    TextButton(
                      onPressed: onDisconnect,
                      style: TextButton.styleFrom(
                        foregroundColor: colors.danger,
                      ),
                      child: const Text('Disconnect'),
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Change connection',
                      primary: false,
                      expanded: true,
                      onPressed: onChange,
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  TextButton(
                    onPressed: onDisconnect,
                    style: TextButton.styleFrom(
                      foregroundColor: colors.danger,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: Space.md),
                    ),
                    child: const Text('Disconnect'),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MetaCell extends StatelessWidget {
  const _MetaCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.4,
            color: colors.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: colors.textPrimary,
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
