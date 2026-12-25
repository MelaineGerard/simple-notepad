import 'package:material_ui/material_ui.dart';
import 'package:simple_notepad/domain/syntax_tokens.dart';
import 'package:simple_notepad/domain/text_search.dart';

class EditorTextController extends TextEditingController {
  final bool Function() _syntaxHighlighting;

  EditorTextController({super.text, this._path, required this._syntaxHighlighting});

  VoidCallback? revealSelection;
  String? _path;
  TextSearch _search = const TextSearch('');
  String? _tokenText;
  String? _tokenLanguage;
  List<SyntaxToken> _tokens = const [];

  set filePath(String? path) {
    if (_path == path) return;
    _path = path;
    notifyListeners();
  }

  String? get language => SyntaxTokens.languageForPath(_path);
  String get query => _search.query;
  bool get caseSensitive => _search.caseSensitive;

  void search(String query, {bool caseSensitive = false}) {
    if (_search.query == query && _search.caseSensitive == caseSensitive) return;
    _search = TextSearch(query, caseSensitive: caseSensitive);
    notifyListeners();
  }

  List<TextMatch> get matches => _search.matchesIn(text);

  int get selectedMatch => matches.indexWhere((match) =>
      match.start == selection.start && match.end == selection.end);

  void selectMatch({bool backwards = false}) {
    final found = matches;
    if (found.isEmpty) return;
    final index = TextSearch.nextIndex(found,
      start: selection.isValid ? selection.start : 0,
      end: selection.isValid ? selection.end : 0,
      backwards: backwards,
    );
    selection = TextSelection(baseOffset: found[index].start, extentOffset: found[index].end);
    revealSelection?.call();
  }

  bool replaceOne(String replacement) {
    if (matches.isEmpty) return false;
    if (selectedMatch < 0) selectMatch();
    final start = selection.start;
    final end = selection.end;
    value = TextEditingValue(
      text: text.replaceRange(start, end, replacement),
      selection: TextSelection.collapsed(offset: start + replacement.length),
    );
    revealSelection?.call();
    return true;
  }

  int replaceAll(String replacement) {
    final found = matches;
    if (found.isEmpty) return 0;
    value = TextEditingValue(
      text: TextSearch.replaceMatches(text, found, replacement),
      selection: const TextSelection.collapsed(offset: 0),
    );
    return found.length;
  }

  static Color _syntaxColor(SyntaxKind kind, ColorScheme scheme) => switch (kind) {
    SyntaxKind.string => scheme.secondary,
    SyntaxKind.comment => scheme.onSurfaceVariant,
    SyntaxKind.keyword => scheme.primary,
    SyntaxKind.number => scheme.tertiary,
  };

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style,
      required bool withComposing}) {
    // Keep Flutter's IME composing underline and range behavior intact.
    if (withComposing && value.isComposingRangeValid && !value.composing.isCollapsed) {
      return super.buildTextSpan(context: context, style: style, withComposing: true);
    }
    final scheme = Theme.of(context).colorScheme;
    final language = this.language;
    final syntaxEnabled = _syntaxHighlighting();
    if (syntaxEnabled && (_tokenText != text || _tokenLanguage != language)) {
      _tokenText = text;
      _tokenLanguage = language;
      _tokens = SyntaxTokens.parse(text, language);
    }
    final tokens = syntaxEnabled ? _tokens : <SyntaxToken>[];
    final found = matches;
    final boundaries = <int>{0, text.length,
      for (final token in tokens) ...[token.start, token.end],
      for (final match in found) ...[match.start, match.end],
    }.toList()..sort();
    final spans = <TextSpan>[];
    var tokenIndex = 0;
    var matchIndex = 0;
    for (var i = 0; i < boundaries.length - 1; i++) {
      final start = boundaries[i];
      final end = boundaries[i + 1];
      while (tokenIndex < tokens.length && tokens[tokenIndex].end <= start) { tokenIndex++; }
      while (matchIndex < found.length && found[matchIndex].end <= start) { matchIndex++; }
      var spanStyle = style ?? const TextStyle();
      if (tokenIndex < tokens.length && tokens[tokenIndex].start <= start) {
        spanStyle = spanStyle.copyWith(color: _syntaxColor(tokens[tokenIndex].kind, scheme));
      }
      if (matchIndex < found.length && found[matchIndex].start <= start) {
        spanStyle = spanStyle.copyWith(
          backgroundColor: scheme.secondaryContainer, color: scheme.onSecondaryContainer,
        );
      }
      spans.add(TextSpan(text: text.substring(start, end), style: spanStyle));
    }
    return TextSpan(style: style, children: spans);
  }
}
