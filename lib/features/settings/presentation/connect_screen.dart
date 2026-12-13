import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:aurenda/core/widgets/focusable_card.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/app_layout.dart';
import '../../../core/utils/url_utils.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../catalog/data/repositories/remote_catalog_repository.dart';
import '../../catalog/data/sources/m3u_source.dart';
import '../../catalog/data/sources/xtream_source.dart';
import '../../catalog/domain/entities/catalog.dart';
import '../../catalog/domain/entities/iptv_credentials.dart';
import '../../../core/config/public_playlists.dart';

class ConnectScreen extends ConsumerStatefulWidget {
  const ConnectScreen({super.key});

  @override
  ConsumerState<ConnectScreen> createState() => _ConnectScreenState();
}

enum _SourceMethod { public, xtream, m3u }

class _ConnectScreenState extends ConsumerState<ConnectScreen> {
  _SourceMethod _method = _SourceMethod.public;
  String _country = 'in';
  String? _category;
  final _serverController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _playlistController = TextEditingController();
  bool _obscurePassword = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _serverController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _playlistController.dispose();
    super.dispose();
  }

  String get _publicUrl =>
      PublicPlaylists.urlFor(country: _country, category: _category);

  IptvCredentials? _buildCredentials() {
    if (_method == _SourceMethod.public) {
      return IptvCredentials(kind: ProviderKind.m3u, m3uUrl: _publicUrl);
    }
    if (_method == _SourceMethod.xtream) {
      final server = _serverController.text.trim();
      final user = _usernameController.text.trim();
      final pass = _passwordController.text;
      if (server.isEmpty || user.isEmpty || pass.isEmpty) {
        setState(
          () => _error = 'Enter the server address, username and password.',
        );
        return null;
      }
      try {
        return IptvCredentials(
          kind: ProviderKind.xtream,
          serverUrl: normalizeServerUrl(server),
          username: user,
          password: pass,
        );
      } on ApiException catch (error) {
        setState(() => _error = error.message);
        return null;
      }
    } else {
      final url = _playlistController.text.trim();
      if (url.isEmpty) {
        setState(() => _error = 'Paste your playlist URL to continue.');
        return null;
      }
      final uri = Uri.tryParse(url);
      if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
        setState(
          () =>
              _error = 'The playlist URL must start with http:// or https://.',
        );
        return null;
      }
      return IptvCredentials(kind: ProviderKind.m3u, m3uUrl: url);
    }
  }

  Future<void> _connect() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _error = null;
      _busy = true;
    });
    final credentials = _buildCredentials();
    if (credentials == null) {
      setState(() => _busy = false);
      return;
    }
    try {
      final repository = RemoteCatalogRepository(
        source: switch (credentials.kind) {
          ProviderKind.xtream => XtreamSource(credentials: credentials),
          ProviderKind.m3u => M3uSource(credentials: credentials),
          ProviderKind.demo => M3uSource(credentials: credentials),
        },
      );
      if (_method != _SourceMethod.public) {
        await repository.authenticate();
      }
      await ref.read(credentialsProvider.notifier).connect(credentials);
      if (!mounted) return;
      context.go('/home');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not connect to that provider. Check the details and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    final hasExisting = ref.watch(credentialsProvider).value != null;
    final theme = Theme.of(context);
    final splitLayout = MediaQuery.sizeOf(context).width >= 1120;

    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasExisting)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.md),
            child: TextButton.icon(
              onPressed: () => context.go('/settings'),
              icon: const Icon(Icons.arrow_back_rounded, size: 17),
              label: const Text('Back to settings'),
            ),
          ),
        if (!splitLayout) ...[
          const BrandMark(),
          const SizedBox(height: Space.xl),
        ],
        Text(
          hasExisting ? 'Switch provider' : 'Connect a provider',
          style: theme.textTheme.displaySmall,
        ),
        const SizedBox(height: 8),
        Text(
          'Use the public iptv-org directory, or connect your own Xtream Codes service or M3U playlist.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: Space.xl),
        Row(
          children: [
            Expanded(
              child: _MethodTab(
                label: 'Public',
                icon: Icons.public_rounded,
                selected: _method == _SourceMethod.public,
                autofocus: !hasExisting,
                onSelect: () {
                  setState(() {
                    _method = _SourceMethod.public;
                    _error = null;
                  });
                },
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: _MethodTab(
                label: 'Xtream',
                icon: Icons.dns_outlined,
                selected: _method == _SourceMethod.xtream,
                onSelect: () {
                  setState(() {
                    _method = _SourceMethod.xtream;
                    _error = null;
                  });
                },
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: _MethodTab(
                label: 'M3U',
                icon: Icons.playlist_play_rounded,
                selected: _method == _SourceMethod.m3u,
                onSelect: () {
                  setState(() {
                    _method = _SourceMethod.m3u;
                    _error = null;
                  });
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.xl),
        if (_method == _SourceMethod.public) ...[
          Container(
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
                    const SizedBox(width: 8),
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
                _PublicChoiceRow(
                  label: 'Region',
                  options: const [
                    PublicPlaylistOption(code: '', name: 'All countries'),
                    ...PublicPlaylists.countries,
                  ],
                  value: _category == null ? _country : '',
                  enabled: _category == null,
                  onSelected: (value) => setState(() {
                    _country = value;
                    _error = null;
                  }),
                ),
                const SizedBox(height: Space.md),
                _PublicChoiceRow(
                  label: 'Category',
                  options: const [
                    PublicPlaylistOption(code: '', name: 'Any category'),
                    ...PublicPlaylists.categories,
                  ],
                  value: _category ?? '',
                  onSelected: (value) => setState(() {
                    _category = value.isEmpty ? null : value;
                    _error = null;
                  }),
                ),
                const SizedBox(height: Space.md),
                Text(
                  _publicUrl,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textFaint,
                  ),
                ),
              ],
            ),
          ),
        ] else if (_method == _SourceMethod.xtream) ...[
          _Field(
            label: 'Server address',
            hint: 'http://your-provider.com:8080',
            controller: _serverController,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: Space.md),
          _Field(
            label: 'Username',
            hint: 'Account username',
            controller: _usernameController,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: Space.md),
          _Field(
            label: 'Password',
            hint: 'Account password',
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _connect(),
            trailing: IconButton(
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 19,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ] else ...[
          _Field(
            label: 'Playlist URL',
            hint: 'https://provider.com/playlist.m3u',
            controller: _playlistController,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _connect(),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: Space.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(Space.md),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(Radii.sm),
              border: Border.all(
                color: AppColors.danger.withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 17,
                  color: AppColors.danger,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _error!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: Space.xl),
        AppButton(
          label: _busy
              ? 'Connecting…'
              : _method == _SourceMethod.public
              ? 'Browse public channels'
              : 'Connect',
          icon: Icons.arrow_forward_rounded,
          expanded: true,
          onPressed: _busy ? null : _connect,
        ),
        const SizedBox(height: Space.lg),
        Row(
          children: [
            Icon(
              _method == _SourceMethod.public
                  ? Icons.info_outline_rounded
                  : Icons.lock_outline_rounded,
              size: 14,
              color: AppColors.textFaint,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _method == _SourceMethod.public
                    ? 'Playlists come from iptv-org.github.io and are fetched directly by this device.'
                    : 'Credentials are stored in this device’s keystore and are never sent anywhere else.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textFaint,
                ),
              ),
            ),
          ],
        ),
      ],
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(layout.gutter),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: splitLayout ? 1020 : 520),
              child: splitLayout
                  ? Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(Radii.xl),
                        border: Border.all(color: AppColors.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Row(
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
                              child: const _ConnectPitch(),
                            ),
                          ),
                          Expanded(
                            flex: 6,
                            child: Padding(
                              padding: const EdgeInsets.all(Space.xxxl),
                              child: form,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Container(
                      padding: const EdgeInsets.all(Space.xl),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(Radii.xl),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: form,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.textInputAction,
    this.onSubmitted,
    this.trailing,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: AppColors.textMuted),
          ),
        ),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          textInputAction: textInputAction,
          onSubmitted: onSubmitted,
          autocorrect: false,
          enableSuggestions: false,
          style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
          decoration: InputDecoration(hintText: hint, suffixIcon: trailing),
        ),
      ],
    );
  }
}

class _MethodTab extends StatelessWidget {
  const _MethodTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onSelect,
    this.autofocus = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onSelect;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return FocusableCard(
      onSelect: onSelect,
      autofocus: autofocus,
      borderRadius: Radii.sm,
      scale: 1.02,
      child: AnimatedContainer(
        duration: Motion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceHigh : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(Radii.sm),
          border: Border.all(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.55)
                : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? AppColors.primaryBright : AppColors.textMuted,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConnectPitch extends StatelessWidget {
  const _ConnectPitch();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const points = [
      (
        Icons.public_rounded,
        'Public directory',
        'iptv-org channels, no account required.',
      ),
      (
        Icons.dns_outlined,
        'Your own provider',
        'Xtream Codes or a direct M3U playlist.',
      ),
      (
        Icons.lock_outline_rounded,
        'Local credentials',
        'Stored in this device’s keystore.',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BrandMark(),
        const SizedBox(height: Space.xxl),
        Text(
          'Live TV,\nwithout the set-top box.',
          style: theme.textTheme.displayMedium,
        ),
        const SizedBox(height: Space.md),
        Text(
          'Aurenda browses your provider and plays the channel you choose. Nothing else.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: Space.xxl),
        for (final point in points) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(Radii.sm),
                ),
                child: Icon(point.$1, size: 16, color: AppColors.textSecondary),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(point.$2, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(point.$3, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.lg),
        ],
      ],
    );
  }
}

class _PublicChoiceRow extends StatelessWidget {
  const _PublicChoiceRow({
    required this.label,
    required this.options,
    required this.value,
    required this.onSelected,
    this.enabled = true,
  });

  final String label;
  final List<PublicPlaylistOption> options;
  final String value;
  final ValueChanged<String> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 32,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Colors.white, Colors.white, Colors.transparent],
              stops: [0, 0.92, 1],
            ).createShader(bounds),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: options.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final option = options[index];
                final selected = option.code == value;
                return FocusableCard(
                  onSelect: enabled ? () => onSelected(option.code) : null,
                  borderRadius: Radii.sm,
                  scale: 1.03,
                  child: AnimatedContainer(
                    duration: Motion.fast,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.surfaceHigh
                          : AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(Radii.sm),
                      border: Border.all(
                        color: selected
                            ? AppColors.primary.withValues(alpha: 0.55)
                            : AppColors.border,
                      ),
                    ),
                    child: Text(
                      option.name,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: enabled
                            ? (selected
                                  ? AppColors.primaryBright
                                  : AppColors.textSecondary)
                            : AppColors.textFaint,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
