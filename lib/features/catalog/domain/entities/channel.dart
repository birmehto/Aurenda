import 'package:meta/meta.dart';

/// A live television channel as exposed by any IPTV provider.
@immutable
class Channel {
  const Channel({
    required this.id,
    required this.name,
    required this.categoryId,
    this.number,
    this.logoUrl,
    this.epgChannelId,
    this.hasArchive = false,
    this.directStreamUrl,
    this.streamHeaders,
  });

  /// Provider-stable identifier (Xtream stream id or a hash of the M3U URL).
  final String id;
  final String name;
  final String categoryId;
  final int? number;
  final String? logoUrl;
  final String? epgChannelId;
  final bool hasArchive;

  /// Only set by playlist providers, which stream directly from the URL.
  final String? directStreamUrl;

  /// Optional HTTP headers declared by `#EXTVLCOPT` (e.g. User-Agent, Referer).
  final Map<String, String>? streamHeaders;

  bool get hasLogo => logoUrl != null && logoUrl!.trim().isNotEmpty;

  factory Channel.fromJson(Map<String, dynamic> json) => Channel(
    id: json['id'] as String,
    name: json['name'] as String,
    categoryId: json['categoryId'] as String? ?? '',
    number: json['number'] as int?,
    logoUrl: json['logoUrl'] as String?,
    epgChannelId: json['epgChannelId'] as String?,
    hasArchive: json['hasArchive'] as bool? ?? false,
    directStreamUrl: json['directStreamUrl'] as String?,
    streamHeaders: json['streamHeaders'] is Map
        ? Map<String, String>.from(
            (json['streamHeaders'] as Map).map(
              (key, value) => MapEntry('$key', '$value'),
            ),
          )
        : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'categoryId': categoryId,
    if (number != null) 'number': number,
    if (logoUrl != null) 'logoUrl': logoUrl,
    if (epgChannelId != null) 'epgChannelId': epgChannelId,
    'hasArchive': hasArchive,
    if (directStreamUrl != null) 'directStreamUrl': directStreamUrl,
    if (streamHeaders != null && streamHeaders!.isNotEmpty)
      'streamHeaders': streamHeaders,
  };

  Channel copyWith({
    String? name,
    String? categoryId,
    int? number,
    String? logoUrl,
    Map<String, String>? streamHeaders,
  }) => Channel(
    id: id,
    name: name ?? this.name,
    categoryId: categoryId ?? this.categoryId,
    number: number ?? this.number,
    logoUrl: logoUrl ?? this.logoUrl,
    epgChannelId: epgChannelId,
    hasArchive: hasArchive,
    directStreamUrl: directStreamUrl,
    streamHeaders: streamHeaders ?? this.streamHeaders,
  );

  @override
  bool operator ==(Object other) => other is Channel && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
