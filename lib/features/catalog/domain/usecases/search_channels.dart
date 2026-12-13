import '../entities/channel.dart';

/// Case-insensitive match across channel name, category name and number.
List<Channel> searchChannels(
  List<Channel> channels,
  String query, {
  Map<String, String> categoryNames = const {},
}) {
  final term = query.trim().toLowerCase();
  if (term.isEmpty) return const [];
  final number = int.tryParse(term);
  return channels
      .where((channel) {
        if (channel.name.toLowerCase().contains(term)) return true;
        final category = categoryNames[channel.categoryId];
        if (category != null && category.toLowerCase().contains(term)) {
          return true;
        }
        if (number != null && channel.number == number) return true;
        return false;
      })
      .toList(growable: false);
}
