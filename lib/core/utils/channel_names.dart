/// Provider catalogues are full of technical suffixes — "(1080p)", "[HD]",
/// "[Geo-blocked]", "4K" — that mean nothing to a viewer and crowd the name on
/// a ten-foot layout. These helpers strip them once, at catalogue build time,
/// so every screen and every provider agrees on the displayed name.
library;

final List<RegExp> _trailingTags = <RegExp>[
  // Quality in brackets or parentheses: (1080p), [4K], (576i)
  RegExp(
    r'\s*[\(\[]\s*(?:[1-4]k|\d{3,4}[pi])\s*[\)\]]\s*$',
    caseSensitive: false,
  ),
  // Bare quality tokens at the end: "Channel 1080p"
  RegExp(r'\s+(?:[1-4]k|\d{3,4}[pi])\s*$', caseSensitive: false),
  // Platform notes providers attach: [Geo-blocked], [Not 24/7], [Offline]
  RegExp(
    r'\s*[\(\[]\s*(?:geo[- ]?blocked|not 24/7|offline|backup|test)\s*[\)\]]\s*$',
    caseSensitive: false,
  ),
  // Resolution words: " - HD", " SD", " UHD"
  RegExp(r'\s*[-–]\s*(?:hd|sd|uhd|fhd)\s*$', caseSensitive: false),
];

/// Returns [name] without trailing technical tags, falling back to the
/// original when stripping would leave nothing useful.
String cleanChannelName(String name) {
  var cleaned = name.trim();
  for (var pass = 0; pass < 4; pass++) {
    final before = cleaned;
    for (final pattern in _trailingTags) {
      cleaned = cleaned.replaceFirst(pattern, '').trim();
    }
    if (cleaned == before) break;
  }
  if (cleaned.length < 2) return name.trim();
  return cleaned.replaceAll(RegExp(r'\s{2,}'), ' ');
}

/// Category names some providers send when a group is unset. They read as an
/// error in the UI, so they get the same treatment as genuinely ungrouped
/// channels.
String cleanCategoryName(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return 'Other';
  final lower = trimmed.toLowerCase();
  if (lower == 'undefined' ||
      lower == 'unknown' ||
      lower == 'null' ||
      lower == 'none' ||
      lower == 'ungrouped' ||
      lower == 'no group') {
    return 'Other';
  }
  return trimmed;
}
