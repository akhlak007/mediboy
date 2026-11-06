// Utility functions for clean text formatting and word-boundary truncation.

/// Truncates [text] to approximately [maxLength] characters ending at a clean word
/// or comma boundary with '...'. If [text] is shorter than or equal to [maxLength],
/// it is returned unmodified.
String truncateAtWordBoundary(String text, {int maxLength = 24}) {
  final trimmed = text.trim();
  if (trimmed.length <= maxLength) return trimmed;

  // Take substring up to maxLength
  final sub = trimmed.substring(0, maxLength);

  // Find the last natural separator (space, comma, dash, semicolon)
  final lastSpace = sub.lastIndexOf(' ');
  final lastComma = sub.lastIndexOf(',');
  final lastSemi = sub.lastIndexOf(';');
  final lastDash = sub.lastIndexOf('-');

  int cutPoint = -1;
  for (final idx in [lastSpace, lastComma, lastSemi, lastDash]) {
    if (idx > cutPoint) {
      cutPoint = idx;
    }
  }

  // If no word/punctuation boundary exists in the first maxLength characters, cut at maxLength
  if (cutPoint <= 0) {
    return '$sub...';
  }

  // Slice at clean boundary and strip any trailing punctuation or whitespace
  final cleanSlice = sub
      .substring(0, cutPoint)
      .replaceAll(RegExp(r'[,.\-;\s]+$'), '');
  return '$cleanSlice...';
}
