import 'package:meta/meta.dart';

/// A single published Android app returned by `birmehto/my-apps-api`.
@immutable
class DeveloperApp {
  const DeveloperApp({
    required this.id,
    required this.name,
    required this.packageName,
    required this.tagline,
    required this.category,
    required this.iconUrl,
    required this.playStoreUrl,
    required this.status,
    required this.sortOrder,
    this.badge = '',
    this.isFeatured = false,
  });

  final String id;
  final String name;
  final String packageName;
  final String tagline;
  final String category;
  final String iconUrl;
  final String playStoreUrl;
  final String status;
  final int sortOrder;
  final String badge;
  final bool isFeatured;

  bool get isLive => status == 'live';

  Uri? get storeUri {
    final uri = Uri.tryParse(playStoreUrl.trim());
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return null;
    return uri;
  }

  static DeveloperApp? tryFromJson(Map<String, dynamic> json) {
    final name = (json['name'] as String?)?.trim() ?? '';
    final packageName = (json['packageName'] as String?)?.trim() ?? '';
    final playStoreUrl = (json['playStoreUrl'] as String?)?.trim() ?? '';
    if (name.isEmpty || packageName.isEmpty || playStoreUrl.isEmpty) {
      return null;
    }
    return DeveloperApp(
      id: (json['id'] as String?)?.trim() ?? packageName,
      name: name,
      packageName: packageName,
      tagline: (json['tagline'] as String?)?.trim() ?? '',
      category: (json['category'] as String?)?.trim() ?? '',
      iconUrl: (json['iconUrl'] as String?)?.trim() ?? '',
      playStoreUrl: playStoreUrl,
      status: (json['status'] as String?)?.trim() ?? '',
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 999,
      badge: (json['badge'] as String?)?.trim() ?? '',
      isFeatured: json['isFeatured'] as bool? ?? false,
    );
  }
}

/// Parsed response from `https://birmehto.github.io/my-apps-api/apps.json`.
@immutable
class MyAppsCatalog {
  const MyAppsCatalog({
    required this.apps,
    this.developerName = 'Bir Mehto',
    this.developerPlayStoreUrl = '',
  });

  final List<DeveloperApp> apps;
  final String developerName;
  final String developerPlayStoreUrl;

  Uri? get developerStoreUri {
    final uri = Uri.tryParse(developerPlayStoreUrl.trim());
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return null;
    return uri;
  }

  /// Parses `apps.json`, keeps only `live` apps excluding [excludePackage],
  /// and sorts by `sortOrder`.
  static MyAppsCatalog parse(
    Map<String, dynamic> json, {
    required String excludePackage,
  }) {
    final developer = json['developer'];
    final devMap = developer is Map<String, dynamic> ? developer : null;
    final rawApps = json['apps'];
    final apps = <DeveloperApp>[];
    if (rawApps is List) {
      for (final entry in rawApps) {
        if (entry is! Map<String, dynamic>) continue;
        final app = DeveloperApp.tryFromJson(entry);
        if (app == null) continue;
        if (!app.isLive || app.packageName == excludePackage) continue;
        apps.add(app);
      }
    }
    apps.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return MyAppsCatalog(
      apps: List.unmodifiable(apps),
      developerName: (devMap?['name'] as String?)?.trim().isNotEmpty == true
          ? (devMap!['name'] as String).trim()
          : 'Bir Mehto',
      developerPlayStoreUrl: (devMap?['playStoreUrl'] as String?)?.trim() ?? '',
    );
  }
}
