import 'package:collection/collection.dart';

import '../../../core/utils/channel_names.dart';
import '../domain/entities/catalog.dart';
import '../domain/entities/category.dart';
import '../domain/entities/channel.dart';

const String kOtherCategoryId = '_other';

/// Normalises provider output into a catalogue: consistent channel ordering,
/// an index by category, and a home for channels with unknown categories.
Catalog buildCatalog({
  required ProviderSession session,
  required List<Category> categories,
  required List<Channel> channels,
}) {
  final cleanedCategories = [
    for (final category in categories)
      category.copyWith(name: cleanCategoryName(category.name)),
  ];
  final knownIds = {for (final category in cleanedCategories) category.id};
  final normalised = <Channel>[];
  var hasOrphans = false;

  for (final channel in channels) {
    final cleaned = channel.copyWith(name: cleanChannelName(channel.name));
    if (cleaned.categoryId.isEmpty || !knownIds.contains(cleaned.categoryId)) {
      hasOrphans = true;
      normalised.add(cleaned.copyWith(categoryId: kOtherCategoryId));
    } else {
      normalised.add(cleaned);
    }
  }

  final allCategories = [...cleanedCategories];
  if (hasOrphans) {
    allCategories.add(
      Category(id: kOtherCategoryId, name: 'Other', sortOrder: 999),
    );
  }

  normalised.sort((a, b) {
    final an = a.number ?? 1 << 30;
    final bn = b.number ?? 1 << 30;
    if (an != bn) return an.compareTo(bn);
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });

  final byCategory = <String, List<Channel>>{};
  for (final channel in normalised) {
    byCategory.putIfAbsent(channel.categoryId, () => []).add(channel);
  }

  return Catalog(
    categories: allCategories,
    channels: normalised,
    byCategory: byCategory.map(
      (key, value) => MapEntry(key, List.unmodifiable(value)),
    ),
    session: session,
  );
}

/// A stable, provider-neutral selection for the home hero carousel: the
/// leading channel from each of the largest categories.
List<Channel> featuredChannels(Catalog catalog, {int limit = 5}) {
  final categories = catalog.populatedCategories.toList()
    ..sort(
      (a, b) => (catalog.byCategory[b.id]?.length ?? 0).compareTo(
        catalog.byCategory[a.id]?.length ?? 0,
      ),
    );
  final picks = <Channel>[];
  final perCategory = <String, int>{};
  var guard = 0;
  while (picks.length < limit && guard < 200) {
    guard++;
    var added = false;
    for (final category in categories) {
      if (picks.length >= limit) break;
      final list = catalog.byCategory[category.id] ?? const [];
      final index = perCategory[category.id] ?? 0;
      if (index < list.length) {
        picks.add(list[index]);
        perCategory[category.id] = index + 1;
        added = true;
      }
    }
    if (!added) break;
  }
  return picks.isEmpty
      ? catalog.channels.take(limit).toList(growable: false)
      : picks.take(limit).toList(growable: false);
}

/// "Trending" is a deterministic cross-section so the rail feels curated
/// without inventing engagement data we do not have.
List<Channel> trendingChannels(Catalog catalog, {int limit = 12}) {
  final sorted = catalog.channels.where((c) => c.hasLogo).toList();
  final pool = sorted.isEmpty ? catalog.channels : sorted;
  if (pool.length <= limit) return pool;
  final step = (pool.length / limit).floor().clamp(1, pool.length);
  final result = <Channel>[];
  for (var i = 0; i < pool.length && result.length < limit; i += step) {
    result.add(pool[i]);
  }
  return result;
}

List<Category> categoriesFor(Catalog catalog) {
  final unique = <String, Category>{};
  for (final category in catalog.categories) {
    if ((catalog.byCategory[category.id]?.isNotEmpty ?? false)) {
      unique[category.id] = category;
    }
  }
  return unique.values.sorted((a, b) => a.sortOrder.compareTo(b.sortOrder));
}
