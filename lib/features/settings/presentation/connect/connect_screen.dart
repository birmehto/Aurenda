import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/public_playlists.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_layout.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/brand_mark.dart';
import '../../application/connect_form_controller.dart';
import 'connect_widgets.dart';
import 'option_sheet.dart';
import '../../../../core/routes/app_routes.dart';

/// First-run / switch-provider screen. All of its state lives in
/// [connectFormProvider], so this stays a [ConsumerWidget].
class ConnectScreen extends ConsumerWidget {
  const ConnectScreen({super.key});

  Future<void> _connect(BuildContext context, WidgetRef ref) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final fields = ref.read(connectFieldsProvider);
    final connected = await ref
        .read(connectFormProvider.notifier)
        .connect(
          server: fields.server.text,
          username: fields.username.text,
          password: fields.password.text,
          playlist: fields.playlist.text,
        );
    if (connected && context.mounted) context.goHome();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = AppLayout.of(context);
    final form = ref.watch(connectFormProvider);
    final fields = ref.watch(connectFieldsProvider);
    final hasExisting = ref.watch(
      credentialsProvider.select((value) => value.value != null),
    );
    final theme = Theme.of(context);
    final splitLayout = MediaQuery.sizeOf(context).width >= 1120;
    final controller = ref.read(connectFormProvider.notifier);

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasExisting)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.md),
            child: TextButton.icon(
              onPressed: () => context.goSettings(),
              icon: const Icon(Icons.arrow_back_rounded, size: 17),
              label: const Text('Back to settings'),
            ),
          ),
        if (!splitLayout) ...[
          const BrandMark(),
          const SizedBox(height: Space.xl),
        ],
        Semantics(
          header: true,
          child: Text(
            hasExisting ? 'Switch provider' : 'Connect a provider',
            style: theme.textTheme.displaySmall,
          ),
        ),
        const SizedBox(height: Space.sm),
        Text(
          'Use the public iptv-org directory, or connect your own Xtream Codes service or M3U playlist.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: Space.xl),
        Row(
          children: [
            Expanded(
              child: SourceMethodTab(
                label: 'Public',
                icon: Icons.public_rounded,
                selected: form.method == SourceMethod.public,
                autofocus: !hasExisting,
                onSelect: () => controller.selectMethod(SourceMethod.public),
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: SourceMethodTab(
                label: 'Xtream',
                icon: Icons.dns_outlined,
                selected: form.method == SourceMethod.xtream,
                onSelect: () => controller.selectMethod(SourceMethod.xtream),
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: SourceMethodTab(
                label: 'M3U',
                icon: Icons.playlist_play_rounded,
                selected: form.method == SourceMethod.m3u,
                onSelect: () => controller.selectMethod(SourceMethod.m3u),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.xl),
        switch (form.method) {
          SourceMethod.public => _PublicDirectoryPanel(form: form),
          SourceMethod.xtream => _XtreamFields(
            form: form,
            fields: fields,
            onSubmit: () => _connect(context, ref),
            onTogglePassword: controller.togglePasswordVisibility,
          ),
          SourceMethod.m3u => ConnectField(
            label: 'Playlist URL',
            hint: 'https://provider.com/playlist.m3u',
            controller: fields.playlist,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _connect(context, ref),
          ),
        },
        if (form.error != null) ...[
          const SizedBox(height: Space.md),
          ConnectErrorBanner(message: form.error!),
        ],
        const SizedBox(height: Space.xl),
        AppButton(
          label: form.busy ? 'Connecting…' : form.actionLabel,
          icon: Icons.arrow_forward_rounded,
          expanded: true,
          onPressed: form.busy ? null : () => _connect(context, ref),
        ),
        const SizedBox(height: Space.lg),
        _FootNote(isPublic: form.isPublic),
      ],
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(layout.gutter),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: splitLayout ? 1020 : 520),
              child: Container(
                padding: splitLayout ? null : const EdgeInsets.all(Space.xl),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(Radii.xl),
                  border: Border.all(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: splitLayout
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: Container(
                              padding: const EdgeInsets.all(Space.xxxl),
                              decoration: const BoxDecoration(
                                border: Border(
                                  right: BorderSide(color: AppColors.border),
                                ),
                              ),
                              child: const ConnectPitch(),
                            ),
                          ),
                          Expanded(
                            flex: 6,
                            child: Padding(
                              padding: const EdgeInsets.all(Space.xxxl),
                              child: body,
                            ),
                          ),
                        ],
                      )
                    : body,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PublicDirectoryPanel extends ConsumerWidget {
  const _PublicDirectoryPanel({required this.form});

  final ConnectFormState form;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final controller = ref.read(connectFormProvider.notifier);
    return Container(
      padding: const EdgeInsets.all(Space.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.public_rounded,
                size: 17,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(
                  'iptv-org public directory',
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          Text(
            'Community-maintained playlists. No account or key required; availability varies by region.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: Space.lg),
          ConnectSelector(
            label: 'Region',
            icon: Icons.public_rounded,
            value: _regionName(form.country),
            onTap: () async {
              final picked = await showPlaylistOptionSheet(
                context,
                title: 'Choose a region',
                searchHint: 'Search countries',
                selectedCode: form.country,
                options: const [
                  PublicPlaylistOption(code: '', name: 'All countries'),
                  ...PublicPlaylists.countries,
                ],
              );
              if (picked == null) return;
              controller.selectCountry(picked.code);
            },
          ),
          const SizedBox(height: Space.md),
          ConnectSelector(
            label: 'Category',
            icon: Icons.category_outlined,
            value: _categoryName(form.category),
            onTap: () async {
              final picked = await showPlaylistOptionSheet(
                context,
                title: 'Choose a category',
                searchHint: 'Search categories',
                selectedCode: form.category ?? '',
                options: const [
                  PublicPlaylistOption(code: '', name: 'Any category'),
                  ...PublicPlaylists.categories,
                ],
              );
              if (picked == null) return;
              controller.selectCategory(picked.code);
            },
          ),
          const SizedBox(height: Space.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: Space.md,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(Radii.sm),
            ),
            child: Text(
              form.publicUrl,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textFaint,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _regionName(String code) {
  if (code.isEmpty) return 'All countries';
  for (final country in PublicPlaylists.countries) {
    if (country.code == code) return country.name;
  }
  return code.toUpperCase();
}

String _categoryName(String? code) {
  if (code == null || code.isEmpty) return 'Any category';
  for (final category in PublicPlaylists.categories) {
    if (category.code == code) return category.name;
  }
  return code;
}

class _XtreamFields extends StatelessWidget {
  const _XtreamFields({
    required this.form,
    required this.fields,
    required this.onSubmit,
    required this.onTogglePassword,
  });

  final ConnectFormState form;
  final ConnectFields fields;
  final VoidCallback onSubmit;
  final VoidCallback onTogglePassword;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ConnectField(
          label: 'Server address',
          hint: 'http://your-provider.com:8080',
          controller: fields.server,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: Space.md),
        ConnectField(
          label: 'Username',
          hint: 'Account username',
          controller: fields.username,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: Space.md),
        ConnectField(
          label: 'Password',
          hint: 'Account password',
          controller: fields.password,
          obscureText: form.obscurePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onSubmit(),
          trailing: IconButton(
            onPressed: onTogglePassword,
            tooltip: form.obscurePassword ? 'Show password' : 'Hide password',
            icon: Icon(
              form.obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              size: 19,
              color: AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _FootNote extends StatelessWidget {
  const _FootNote({required this.isPublic});

  final bool isPublic;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          isPublic ? Icons.info_outline_rounded : Icons.lock_outline_rounded,
          size: 14,
          color: AppColors.textFaint,
        ),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Text(
            isPublic
                ? 'Playlists come from iptv-org.github.io and are fetched directly by this device.'
                : 'Credentials are stored in this device’s keystore and are never sent anywhere else.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.textFaint),
          ),
        ),
      ],
    );
  }
}
