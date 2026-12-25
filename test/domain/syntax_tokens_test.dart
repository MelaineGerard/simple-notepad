import 'package:flutter_test/flutter_test.dart';
import 'package:simple_notepad/domain/syntax_tokens.dart';

void main() {
  test('extension detection falls back to plain text and handles case', () {
    expect(SyntaxTokens.languageForPath('/tmp/FILE.JSON'), 'json');
    expect(SyntaxTokens.languageForPath('/tmp/script.py'), 'python');
    expect(SyntaxTokens.languageForPath('/tmp/config.yml'), 'yaml');
    expect(SyntaxTokens.languageForPath('/tmp/readme.md'), 'markdown');
    expect(SyntaxTokens.languageForPath('/tmp/file.unknown'), isNull);
    expect(SyntaxTokens.parse('no special syntax', null), isEmpty);
  });

  test('strings shield comment markers and token ranges never overlap', () {
    const source = 'const value = "// literal"; // real comment\nreturn 42;';
    final tokens = SyntaxTokens.parse(source, 'javascript');
    expect(tokens.where((token) => token.kind == SyntaxKind.string).length, 1);
    expect(tokens.where((token) => token.kind == SyntaxKind.comment).length, 1);
    expect(tokens.any((token) => token.kind == SyntaxKind.number), isTrue);
    for (var i = 1; i < tokens.length; i++) {
      expect(tokens[i].start, greaterThanOrEqualTo(tokens[i - 1].end));
    }
  });

  test('unterminated block comments consume the tail once and large files fall back', () {
    final source = '/* ' * 20000;
    final tokens = SyntaxTokens.parse(source, 'javascript');
    expect(tokens.length, 1);
    expect(tokens.single.start, 0);
    expect(tokens.single.end, source.length);
    expect(SyntaxTokens.parse('x' * (SyntaxTokens.maxHighlightCharacters + 1), 'python'), isEmpty);
  });
}
