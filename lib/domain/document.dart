import 'package:characters/characters.dart';
import 'package:simple_notepad/domain/document_selection.dart';
import 'package:simple_notepad/domain/observable.dart';
import 'package:simple_notepad/domain/text_encoding.dart';

class Document extends Observable {
  static const _maxTitleLength = 30;

  /// Bounded so that naming a tab never copies a huge line.
  static final _firstWords = RegExp(r'\S[^\r\n]{0,500}', unicode: true);

  static int _nextId = 0;
  final int id = _nextId++;
  String? _path;
  String _text;
  DocumentSelection _selection = const DocumentSelection.none();
  TextEncoding _encoding;
  int _revision = 0;
  bool _externalChange = false;
  String _savedText;
  TextEncoding _savedEncoding;

  Document({String text = '', this._path, TextEncoding encoding = TextEncoding.utf8})
      : _text = text, _encoding = encoding,
        _savedText = text, _savedEncoding = encoding;

  String? get path => _path;

  /// The file name or, for a document without a file, its first words.
  String get name => _path == null ? _titleFromText() : _path!.split(RegExp(r'[/\\]')).last;

  String _titleFromText() {
    final line = _firstWords.stringMatch(_text)?.trimRight().replaceAll(RegExp(r'\s+'), ' ');
    if (line == null) return 'Untitled';
    final characters = line.characters;
    if (characters.length <= _maxTitleLength) return line;
    return '${characters.take(_maxTitleLength).toString().trimRight()}…';
  }

  String get text => _text;
  DocumentSelection get selection => _selection;
  TextEncoding get encoding => _encoding;
  TextEncoding get savedEncoding => _savedEncoding;
  bool get isDirty => _externalChange || _text != _savedText || _encoding != _savedEncoding;

  /// Increases with every change that matters to a pending save or close.
  /// Moving the cursor does not count.
  int get revision => _revision;

  set text(String value) => edit(value, const DocumentSelection.none());
  set selection(DocumentSelection value) => edit(_text, value);

  void edit(String text, DocumentSelection selection) {
    final textChanged = text != _text;
    if (!textChanged && selection == _selection) return;
    if (textChanged) _revision++;
    _text = text;
    _selection = selection;
    notifyListeners();
  }

  set encoding(TextEncoding value) {
    if (_encoding == value) return;
    _encoding = value;
    _revision++;
    notifyListeners();
  }

  void markSaved(String savedText, TextEncoding savedEncoding, String savedPath) {
    _revision++;
    _externalChange = false;
    _savedText = savedText;
    _savedEncoding = savedEncoding;
    _path = savedPath;
    notifyListeners();
  }

  void markExternalChange() {
    _externalChange = true;
    _revision++;
    notifyListeners();
  }
}
