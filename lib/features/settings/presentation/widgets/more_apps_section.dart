import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../application/my_apps_provider.dart';
import '../../domain/developer_app.dart';
import 'settings_widgets.dart';

/// Displays other live Android apps by Bir Mehto from `my-apps-api`.
/// Collapses silently when offline without cache or when no other live apps exist.
class MoreAppsSection extends ConsumerWidget {
  const MoreAppsSection({super.key});

  Future<void> _open(Uri? uri) async {
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(myAppsProvider).value;
    if (catalog == null || catalog.apps.isEmpty) {
      return const SizedBox.shrink();
    }

    final developerUri = catalog.developerStoreUri;
    return SettingsSection(
      title: 'More apps',
      children: [
        for (final app in catalog.apps)
          _DeveloperAppTile(app: app, onTap: () => _open(app.storeUri)),
        if (developerUri != null)
          SettingsTile(
            title: 'All apps by ${catalog.developerName}',
            subtitle: 'View developer page on Google Play.',
            icon: Icons.storefront_outlined,
            onTap: () => _open(developerUri),
          ),
      ],
    );
  }
}

class _DeveloperAppTile extends StatelessWidget {
  const _DeveloperAppTile({required this.app, required this.onTap});

  final DeveloperApp app;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final accent = context.accentColor;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: Space.md,
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: SizedBox(
                width: 44,
                height: 44,
                child: app.iconUrl.isEmpty
                    ? _AppIconFallback(colors: colors, accent: accent)
                    : CachedNetworkImage(
                        imageUrl: app.iconUrl,
                        fit: BoxFit.cover,
                        memCacheWidth: 132,
                        filterQuality: FilterQuality.low,
                        placeholder: (_, _) =>
                            _AppIconFallback(colors: colors, accent: accent),
                        errorWidget: (_, _, _) =>
                            _AppIconFallback(colors: colors, accent: accent),
                      ),
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          app.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (app.badge.isNotEmpty) ...[
                        const SizedBox(width: Space.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(Radii.xs),
                          ),
                          child: Text(
                            app.badge,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (app.tagline.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      app.tagline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: Space.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.md,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
              child: Text(
                'Get',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppIconFallback extends StatelessWidget {
  const _AppIconFallback({required this.colors, required this.accent});

  final AirlitColors colors;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: colors.surfaceElevated,
      child: Center(child: Icon(Icons.apps_rounded, size: 22, color: accent)),
    );
  }
}
