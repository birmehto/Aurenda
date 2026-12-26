import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show TextEditingController;
import 'package:meta/meta.dart';

import '../../../../core/config/public_playlists.dart';
import '../../../../core/di/providers.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/url_utils.dart';
import '../../catalog/domain/entities/catalog.dart';
import '../../catalog/domain/entities/iptv_credentials.dart';

/// Which provider source the connect screen is collecting details for.
enum SourceMethod { public, xtream, m3u }

/// Everything the connect screen needs to render, in one immutable value.
@immutable
class ConnectFormState {
  const ConnectFormState({
    this.method = SourceMethod.public,
    this.country = 'in',
    this.category,
    this.busy = false,
    this.error,
    this.obscurePassword = true,
  });

  final SourceMethod method;
  final String country;
  final String? category;
  final bool busy;
  final String? error;
  final bool obscurePassword;

  bool get isPublic => method == SourceMethod.public;

  String get publicUrl =>
      PublicPlaylists.urlFor(country: country, category: category);

  String get actionLabel => switch (method) {
    SourceMethod.public => 'Browse public channels',
    SourceMethod.xtream || SourceMethod.m3u => 'Connect',
  };

  ConnectFormState copyWith({
    SourceMethod? method,
    String? country,
    String? category,
    bool clearCategory = false,
    bool? busy,
    String? error,
    bool clearError = false,
    bool? obscurePassword,
  }) => ConnectFormState(
    method: method ?? this.method,
    country: country ?? this.country,
    category: clearCategory ? null : (category ?? this.category),
    busy: busy ?? this.busy,
    error: clearError ? null : (error ?? this.error),
    obscurePassword: obscurePassword ?? this.obscurePassword,
  );
}

/// Form state for the connect flow. Lives in Riverpod so the screen itself can
/// stay a stateless [ConsumerWidget] and no widget-local flags drift out of
/// sync with the connection in flight.
class ConnectFormController extends Notifier<ConnectFormState> {
  static const _logger = AppLogger('connect');

  @override
  ConnectFormState build() {
    final prefs = ref.read(appPreferencesProvider);
    return ConnectFormState(
      country: prefs.readConnectCountry(),
      category: prefs.readConnectCategory(),
    );
  }

  void selectMethod(SourceMethod method) {
    if (method == state.method) return;
    state = state.copyWith(method: method, clearError: true);
    _logger.debug('Source method selected', method.name);
  }

  void selectCountry(String country) {
    state = state.copyWith(country: country, clearError: true);
    ref.read(appPreferencesProvider).writeConnectCountry(country);
    _logger.debug('Region selected', country);
  }

  void selectCategory(String? category) {
    state = category == null || category.isEmpty
        ? state.copyWith(clearCategory: true, clearError: true)
        : state.copyWith(category: category, clearError: true);
    ref.read(appPreferencesProvider).writeConnectCategory(category);
  }

  void togglePasswordVisibility() {
    state = state.copyWith(obscurePassword: !state.obscurePassword);
  }

  void reportError(String message) {
    state = state.copyWith(error: message, busy: false);
  }

  /// Validates the typed details and connects the provider.
  ///
  /// Returns true when the caller should navigate on, false when the screen
  /// keeps showing the form (validation or connection failed).
  Future<bool> connect({
    required String server,
    required String username,
    required String password,
    required String playlist,
  }) async {
    if (state.busy) return false;
    final credentials = _credentialsFor(
      server: server,
      username: username,
      password: password,
      playlist: playlist,
    );
    if (credentials == null) {
      _logger.debug('Connection details failed validation');
      return false;
    }

    _logger.info(
      'Connecting to provider',
      detail: '${credentials.kind.name} · ${credentials.displayHost}',
    );
    state = state.copyWith(busy: true, clearError: true);
    final credentialsController = ref.read(credentialsProvider.notifier);
    try {
      final repository = ref.read(catalogRepositoryFactoryProvider)(
        credentials,
      );
      if (!state.isPublic) await repository.authenticate();
      await credentialsController.connect(credentials);
      if (!ref.mounted) return false;
      state = state.copyWith(busy: false);
      _logger.info(
        'Provider connected',
        detail: '${credentials.kind.name} · ${credentials.displayHost}',
      );
      return true;
    } on ApiException catch (error) {
      _logger.warn('Provider connection failed', error: error.message);
      if (ref.mounted) {
        state = state.copyWith(busy: false, error: error.message);
      }
      return false;
    } catch (error) {
      _logger.error('Unexpected provider connection failure', error);
      if (ref.mounted) {
        state = state.copyWith(
          busy: false,
          error: 'Could not connect to that provider. Check the details and try again.',
        );
      }
      return false;
    }
  }

  IptvCredentials? _credentialsFor({
    required String server,
    required String username,
    required String password,
    required String playlist,
  }) {
    switch (state.method) {
      case SourceMethod.public:
        return IptvCredentials(kind: ProviderKind.m3u, m3uUrl: state.publicUrl);
      case SourceMethod.xtream:
        final address = server.trim();
        final user = username.trim();
        if (address.isEmpty || user.isEmpty || password.isEmpty) {
          reportError('Enter the server address, username and password.');
          return null;
        }
        try {
          return IptvCredentials(
            kind: ProviderKind.xtream,
            serverUrl: normalizeServerUrl(address),
            username: user,
            password: password,
          );
        } on ApiException catch (error) {
          reportError(error.message);
          return null;
        }
      case SourceMethod.m3u:
        final url = playlist.trim();
        if (url.isEmpty) {
          reportError('Paste your playlist URL to continue.');
          return null;
        }
        final uri = Uri.tryParse(url);
        if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
          reportError('The playlist URL must start with http:// or https://.');
          return null;
        }
        return IptvCredentials(kind: ProviderKind.m3u, m3uUrl: url);
    }
  }
}

/// Kept for the session, not auto-disposed: reopening "Switch provider" shows
/// the region and category you last chose instead of resetting to India.
final connectFormProvider =
    NotifierProvider<ConnectFormController, ConnectFormState>(
      ConnectFormController.new,
    );

/// The text fields for the three source methods, owned by Riverpod so the
/// screen widget keeps no controllers of its own.
class ConnectFields {
  final TextEditingController server = TextEditingController();
  final TextEditingController username = TextEditingController();
  final TextEditingController password = TextEditingController();
  final TextEditingController playlist = TextEditingController();

  void dispose() {
    server.dispose();
    username.dispose();
    password.dispose();
    playlist.dispose();
  }
}

final connectFieldsProvider = Provider.autoDispose<ConnectFields>((ref) {
  final fields = ConnectFields();
  ref.onDispose(fields.dispose);
  return fields;
});
