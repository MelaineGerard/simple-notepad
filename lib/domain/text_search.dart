class TextMatch {
  final int start;
  final int end;
  const TextMatch(this.start, this.end);
}

/// Literal search and replacement.
class TextSearch {
  final String query;
  final bool caseSensitive;
  const TextSearch(this.query, {this.caseSensitive = false});

  List<TextMatch> matchesIn(String text) {
    if (query.isEmpty) return const [];
    return RegExp(RegExp.escape(query), caseSensitive: caseSensitive, unicode: true)
        .allMatches(text).map((match) => TextMatch(match.start, match.end)).toList();
  }

  /// Index of the match to visit from the selected range, wrapping around.
  /// [found] must not be empty.
  static int nextIndex(List<TextMatch> found,
      {required int start, required int end, bool backwards = false}) {
    final index = backwards
        ? found.lastIndexWhere((match) => match.end <= start)
        : found.indexWhere((match) => match.start >= end);
    if (index >= 0) return index;
    return backwards ? found.length - 1 : 0;
  }

  static String replaceMatches(String text, List<TextMatch> found, String replacement) {
    final output = StringBuffer();
    var offset = 0;
    for (final match in found) {
      output.write(text.substring(offset, match.start));
      output.write(replacement);
      offset = match.end;
    }
    output.write(text.substring(offset));
    return output.toString();
  }
}
