import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_layout.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/brand_mark.dart';
import '../../../../core/widgets/theme_palette_picker.dart';
import '../../../catalog/application/catalog_providers.dart';
import '../../application/connect_form_controller.dart';
import '../../application/settings_controller.dart';
import 'connect_widgets.dart';

/// First-run and switch-provider screen with a flat segmented source picker
/// for user-supplied Xtream Codes API logins and M3U/M3U8 playlist URLs.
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
    if (connected && context.mounted) {
      context.goHome();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = AppLayout.of(context);
    final colors = context.colors;
    final form = ref.watch(connectFormProvider);
    final fields = ref.watch(connectFieldsProvider);
    final hasExisting = ref.watch(
      credentialsProvider.select((value) => value.value != null),
    );
    final theme = Theme.of(context);
    final splitLayout = MediaQuery.sizeOf(context).width >= 1040;
    final controller = ref.read(connectFormProvider.notifier);

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasExisting)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.sm),
            child: TextButton.icon(
              autofocus: hasExisting,
              onPressed: () => context.goSettings(),
              icon: const Icon(Icons.arrow_back_rounded, size: 17),
              label: const Text('Back to settings'),
            ),
          ),
        if (!splitLayout) ...[
          const BrandMark(size: 28),
          const SizedBox(height: Space.lg),
        ],
        Semantics(
          header: true,
          child: Text(
            hasExisting ? 'Switch provider' : 'Connect your source',
            style: theme.textTheme.displaySmall,
          ),
        ),
        const SizedBox(height: Space.xs),
        Text(
          'Connect your own Xtream Codes login or M3U playlist URL.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: Space.lg),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            borderRadius: BorderRadius.circular(Radii.md),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: SourceMethodTab(
                  label: 'Xtream',
                  icon: Icons.dns_outlined,
                  selected: form.method == SourceMethod.xtream,
                  autofocus: !hasExisting,
                  onSelect: () => controller.selectMethod(SourceMethod.xtream),
                ),
              ),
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
        ),
        const SizedBox(height: Space.xl),
        switch (form.method) {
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
          expanded: true,
          onPressed: form.busy ? null : () => _connect(context, ref),
        ),
        const SizedBox(height: Space.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                Icons.lock_outline_rounded,
                size: 14,
                color: colors.textMuted,
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Text(
                'Credentials are stored in this device’s keystore only.',
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.xs),
        Text(
          'Airlit is a media player only and provides no channels, playlists, or subscriptions.',
          style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: Space.lg),
        Divider(height: 1, color: colors.border),
        const SizedBox(height: Space.sm),
        Center(
          child: ThemePalettePicker(
            selected: ref.watch(settingsProvider.select((s) => s.palette)),
            compact: true,
            onSelected: ref.read(settingsProvider.notifier).setPalette,
          ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: splitLayout
            ? Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Container(
                      height: double.infinity,
                      decoration: BoxDecoration(
                        color: colors.surface,
                        border: Border(right: BorderSide(color: colors.border)),
                      ),
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.huge,
                            vertical: Space.xxl,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: const ConnectPitch(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 6,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.huge,
                          vertical: Space.xxl,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: body,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: layout.gutter,
                    vertical: Space.xl,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: body,
                  ),
                ),
              ),
      ),
    );
  }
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
    final colors = context.colors;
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
              color: colors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}
