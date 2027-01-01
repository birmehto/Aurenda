import 'package:meta/meta.dart';

import 'channel.dart';
import 'category.dart';

final Expando<Map<String, Category>> _categoryIndex =
    Expando<Map<String, Category>>('catalog-categories');
final Expando<Map<String, Channel>> _channelIndex =
    Expando<Map<String, Channel>>('catalog-channels');

/// An immutable snapshot of a provider's live catalogue.
@immutable
class Catalog {
  const Catalog({
    required this.categories,
    required this.channels,
    required this.byCategory,
    required this.session,
  });

  final List<Category> categories;
  final List<Channel> channels;
  final Map<String, List<Channel>> byCategory;
  final ProviderSession session;

  bool get isEmpty => channels.isEmpty;

  Map<String, Category> get _categoriesById {
    var map = _categoryIndex[this];
    if (map == null) {
      map = {for (final category in categories) category.id: category};
      _categoryIndex[this] = map;
    }
    return map;
  }

  Map<String, Channel> get _channelsById {
    var map = _channelIndex[this];
    if (map == null) {
      map = {for (final channel in channels) channel.id: channel};
      _channelIndex[this] = map;
    }
    return map;
  }

  Category? categoryById(String id) => _categoriesById[id];

  String categoryName(String id) =>
      _categoriesById[id]?.name ?? 'Uncategorised';

  Channel? channelById(String id) => _channelsById[id];

  List<Channel> channelsIn(String? categoryId) {
    if (categoryId == null) return channels;
    return byCategory[categoryId] ?? const [];
  }

  /// Categories that actually contain channels, in provider order.
  List<Category> get populatedCategories => categories
      .where((c) => (byCategory[c.id]?.isNotEmpty ?? false))
      .toList(growable: false);
}

/// Metadata about the connected provider and account.
@immutable
class ProviderSession {
  const ProviderSession({
    required this.providerName,
    required this.kind,
    required this.isDemo,
    this.username,
    this.status,
    this.expiresAt,
    this.maxConnections,
    this.activeConnections,
    this.timezone,
  });

  final String providerName;
  final ProviderKind kind;
  final bool isDemo;
  final String? username;
  final String? status;
  final DateTime? expiresAt;
  final int? maxConnections;
  final int? activeConnections;
  final String? timezone;

  bool get isActive => isDemo || (status?.toLowerCase() == 'active');

  factory ProviderSession.fromJson(Map<String, dynamic> json) =>
      ProviderSession(
        providerName: json['providerName'] as String,
        kind: ProviderKind.values.byName(json['kind'] as String),
        isDemo: json['isDemo'] as bool? ?? false,
        username: json['username'] as String?,
        status: json['status'] as String?,
        expiresAt: json['expiresAt'] == null
            ? null
            : DateTime.tryParse(json['expiresAt'] as String),
        maxConnections: json['maxConnections'] as int?,
        activeConnections: json['activeConnections'] as int?,
        timezone: json['timezone'] as String?,
      );

  Map<String, dynamic> toJson() => {
    'providerName': providerName,
    'kind': kind.name,
    'isDemo': isDemo,
    if (username != null) 'username': username,
    if (status != null) 'status': status,
    if (expiresAt != null) 'expiresAt': expiresAt!.toIso8601String(),
    if (maxConnections != null) 'maxConnections': maxConnections,
    if (activeConnections != null) 'activeConnections': activeConnections,
    if (timezone != null) 'timezone': timezone,
  };
}

enum ProviderKind { xtream, m3u, demo }
