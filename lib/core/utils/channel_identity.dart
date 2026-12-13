import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Pure helpers that turn a channel name into a stable visual identity.
abstract final class ChannelIdentity {
  static const Set<String> _noise = {
    'hd',
    'full',
    'fhd',
    'uhd',
    '4k',
    '8k',
    'tv',
    'channel',
    'live',
    'plus',
    'the',
    'and',
    'of',
    '24',
    '24/7',
  };

  static String initials(String name) {
    final words = name
        .replaceAll(RegExp(r'[^A-Za-z0-9\+ ]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .where((w) => !_noise.contains(w.toLowerCase()))
        .toList();
    final source = words.isEmpty ? [name] : words;
    if (source.length == 1) {
      final runes = source.first.runes.take(2).toList();
      return String.fromCharCodes(runes).toUpperCase();
    }
    return '${String.fromCharCode(source.first.runes.first)}'
            '${String.fromCharCode(source[1].runes.first)}'
        .toUpperCase();
  }

  static List<Color> palette(String seed) {
    final index =
        seed.codeUnits.fold<int>(
          7,
          (acc, unit) => (acc * 31 + unit) & 0x7fffffff,
        ) %
        AppColors.channelPalettes.length;
    return AppColors.channelPalettes[index];
  }
}
