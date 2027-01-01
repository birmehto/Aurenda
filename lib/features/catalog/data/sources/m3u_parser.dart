import 'dart:convert' show LineSplitter;

import '../../domain/entities/category.dart';
import '../../domain/entities/channel.dart';
import '../../../player/domain/playback_request.dart';
import '../../../../core/utils/channel_names.dart';
import '../../../../core/utils/url_utils.dart';

/// Pure M3U/M3U8 playlist parser (kept dependency-free so it is easy to test).
class ParsedPlaylist {
  const ParsedPlaylist({required this.channels, required this.categories});
  final List<Channel> channels;
  final List<Category> categories;
}

ParsedPlaylist parseM3uPlaylist(String content) {
  final channels = <Channel>[];
  final categories = <Category>[];
  final seenCategories = <String>{};
  final seenIds = <String>{};

  _PlaylistEntry? pending;
  // `#EXTGRP` belongs to the entry immediately around it (it appears either
  // before or after `#EXTINF`), so it is cleared once a channel consumes it
  // instead of leaking into every later ungrouped channel.
  String? pendingGroup;
  final pendingHeaders = <String, String>{};
  var lineNumber = 0;

  final cleanedContent = content.startsWith('\uFEFF')
      ? content.substring(1)
      : content;
  for (final rawLine in LineSplitter.split(cleanedContent)) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    lineNumber++;

    if (line.startsWith('#EXTINF:')) {
      pending = _parseExtInf(line, lineNumber);
      continue;
    }
    if (line.startsWith('#EXTVLCOPT:')) {
      final option = line.substring('#EXTVLCOPT:'.length).trim();
      final sep = option.indexOf('=');
      if (sep > 0) {
        final key = option.substring(0, sep).trim().toLowerCase();
        final value = option.substring(sep + 1).trim();
        if (value.isNotEmpty) {
          if (key == 'http-user-agent') {
            pendingHeaders['User-Agent'] = value;
          } else if (key == 'http-referrer' || key == 'http-referer') {
            pendingHeaders['Referer'] = value;
          }
        }
      }
      continue;
    }
    if (line.startsWith('#EXTGRP:')) {
      final group = line.substring('#EXTGRP:'.length).trim();
      if (group.isNotEmpty) {
        pendingGroup = group;
        if (pending != null) pending.group = group;
      }
      continue;
    }
    if (line.startsWith('#')) continue;
    if (pending == null) continue;

    final url = line;
    if (!_isPlayableUrl(url)) {
      pending = null;
      pendingGroup = null;
      pendingHeaders.clear();
      continue;
    }

    final attributeGroup = pending.attributes['group-title']?.trim();
    final rawGroup = [pending.group, attributeGroup, pendingGroup].firstWhere(
      (value) => value != null && value.isNotEmpty,
      orElse: () => 'Uncategorised',
    )!;
    // Public directories often pack several groups into one attribute, e.g.
    // "Movies;Series". The first is the primary shelf for the channel.
    final groupName = rawGroup.split(';').first.trim().isEmpty
        ? rawGroup
        : rawGroup.split(';').first.trim();
    final categoryId = slugify(groupName);
    if (seenCategories.add(categoryId)) {
      categories.add(
        Category(id: categoryId, name: groupName, sortOrder: categories.length),
      );
    }

    final displayTitle = _stripQualitySuffix(pending.title);
    var id = stableHash('$groupName|${pending.title}|$url');
    if (!seenIds.add(id)) {
      var suffix = 2;
      while (!seenIds.add('$id-$suffix')) {
        suffix++;
      }
      id = '$id-$suffix';
    }

    final logo = pending.attributes['tvg-logo']?.trim();
    channels.add(
      Channel(
        id: id,
        name: displayTitle,
        categoryId: categoryId,
        number:
            int.tryParse(pending.attributes['tvg-chno'] ?? '') ??
            channels.length + 1,
        logoUrl: (logo == null || logo.isEmpty) ? null : logo,
        epgChannelId: pending.attributes['tvg-id'],
        directStreamUrl: url,
        streamHeaders: pendingHeaders.isEmpty
            ? const {}
            : Map<String, String>.unmodifiable(pendingHeaders),
      ),
    );
    pending = null;
    pendingGroup = null;
    pendingHeaders.clear();
  }

  return ParsedPlaylist(channels: channels, categories: categories);
}

String _stripQualitySuffix(String title) => cleanChannelName(title);

bool _isPlayableUrl(String url) {
  final uri = Uri.tryParse(url);
  return uri != null &&
      uri.hasScheme &&
      (uri.scheme == 'http' || uri.scheme == 'https');
}

class _PlaylistEntry {
  _PlaylistEntry({required this.title, required this.attributes});
  final String title;
  final Map<String, String> attributes;
  String? group;
}

final RegExp _durationPattern = RegExp(r'^-?\d+(?:\.\d+)?\s*');
final RegExp _attributePattern = RegExp(r'([A-Za-z0-9_-]+)=("[^"]*"|[^\s]+)');

_PlaylistEntry _parseExtInf(String line, int lineNumber) {
  var rest = line.substring('#EXTINF:'.length).trimLeft();
  // Drop the duration token, e.g. "-1" or "10.5".
  final durationMatch = _durationPattern.firstMatch(rest);
  if (durationMatch != null) rest = rest.substring(durationMatch.end);

  final commaIndex = _firstUnquotedComma(rest);
  final attributeText = commaIndex == -1 ? rest : rest.substring(0, commaIndex);
  final title = commaIndex == -1
      ? 'Channel $lineNumber'
      : rest.substring(commaIndex + 1).trim();

  final attributes = <String, String>{};
  for (final match in _attributePattern.allMatches(attributeText)) {
    var value = match.group(2) ?? '';
    if (value.length >= 2 && value.startsWith('"') && value.endsWith('"')) {
      value = value.substring(1, value.length - 1);
    }
    attributes[match.group(1)!.toLowerCase()] = value;
  }

  return _PlaylistEntry(
    title: title.isEmpty ? 'Channel $lineNumber' : title,
    attributes: attributes,
  );
}

int _firstUnquotedComma(String value) {
  var inQuotes = false;
  for (var i = 0; i < value.length; i++) {
    final char = value[i];
    if (char == '"') inQuotes = !inQuotes;
    if (char == ',' && !inQuotes) return i;
  }
  return -1;
}

PlaybackSource m3uPlaybackSource(Channel channel) {
  final url = channel.directStreamUrl;
  if (url == null || url.isEmpty) {
    return const PlaybackSource(candidates: []);
  }
  return PlaybackSource(
    candidates: [url],
    headers: channel.streamHeaders ?? const {},
  );
}
