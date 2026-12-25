import 'package:simple_notepad/application/ports/document_picker.dart';
import 'package:simple_notepad/application/ports/document_storage.dart';
import 'package:simple_notepad/application/ports/user_prompts.dart';
import 'package:simple_notepad/domain/document.dart';
import 'package:simple_notepad/domain/document_selection.dart';
import 'package:simple_notepad/domain/observable.dart';
import 'package:simple_notepad/domain/text_encoding.dart';

class DocumentWorkspace extends Observable {
  final DocumentStorage _storage;
  final DocumentPicker _picker;
  final List<Document> _documents = [];
  int _activeIndex = 0;
  bool _disposed = false;
  Set<Document> _discardOnQuit = {};

  DocumentWorkspace({required this._storage, required this._picker}) {
    newDocument();
  }

  List<Document> get documents => List.unmodifiable(_documents);
  Document get active => _documents[_activeIndex];
  int get activeIndex => _activeIndex;

  Document newDocument() {
    final document = Document();
    _attach(document);
    return document;
  }

  void _attach(Document document) {
    _documents.add(document);
    document.addListener(notifyListeners);
    _activeIndex = _documents.length - 1;
    notifyListeners();
  }

  void select(int index) {
    if (index < 0 || index >= _documents.length) return;
    _activeIndex = index;
    notifyListeners();
  }

  Future<Document?> open({TextEncoding? encoding}) async {
    final path = await _picker.pickOpenPath();
    if (path == null) return null;
    return openPath(path, encoding: encoding);
  }

  Future<Document> openPath(String path, {TextEncoding? encoding}) async {
    final existing = _documents.indexWhere((document) => document.path == path);
    if (existing >= 0) {
      if (encoding != null && encoding != _documents[existing].encoding) {
        throw StateError('Close this tab before reopening the file with a different encoding.');
      }
      select(existing);
      return active;
    }
    final bytes = await _storage.read(path);
    final actualEncoding = encoding ?? TextEncoding.detect(bytes);
    final text = actualEncoding.decode(bytes);
    final document = Document(text: text, path: path, encoding: actualEncoding);
    _attach(document);
    return document;
  }

  Future<bool> save(Document document, UserPrompts prompts, {bool saveAs = false}) async {
    var path = document.path;
    final needsPath = saveAs || path == null;
    String? fileName;
    if (needsPath) {
      fileName = await prompts.requestFileName(path == null ? 'untitled.txt' : document.name);
      if (fileName == null) return false;
    }
    final text = document.text;
    final encoding = document.encoding;
    // Strict conversion happens before opening a picker or modifying a file.
    final bytes = encoding.encode(text);
    if (needsPath) {
      path = await _picker.pickSavePath(fileName!);
      if (path == null) return false;
      if (await _storage.exists(path) && !await prompts.confirmOverwrite(path)) return false;
    }
    await _storage.write(path, bytes);
    for (final other in _documents) {
      if (other != document && other.path == path) other.markExternalChange();
    }
    document.markSaved(text, encoding, path);
    return true;
  }

  Future<UnsavedChoice?> _resolveUnsaved(Document document, UserPrompts prompts) async {
    if (!document.isDirty) return null;
    final revision = document.revision;
    final choice = await prompts.confirmUnsaved(document);
    final resolved = switch (choice) {
      UnsavedChoice.cancel => false,
      UnsavedChoice.discard => document.revision == revision,
      UnsavedChoice.save => await save(document, prompts) && !document.isDirty,
    };
    return resolved ? choice : UnsavedChoice.cancel;
  }

  Future<bool> close(Document document, UserPrompts prompts) async {
    if (await _resolveUnsaved(document, prompts) == UnsavedChoice.cancel) return false;
    final index = _documents.indexOf(document);
    if (index < 0) return false;
    _documents.removeAt(index);
    document.removeListener(notifyListeners);
    if (_documents.isEmpty) {
      newDocument();
    } else {
      if (index < _activeIndex) _activeIndex--;
      _activeIndex = _activeIndex.clamp(0, _documents.length - 1).toInt();
      notifyListeners();
    }
    document.dispose();
    return true;
  }

  /// With [keepDrafts], unsaved documents are left to the saved session instead
  /// of being asked about.
  Future<bool> canQuit(UserPrompts prompts, {bool keepDrafts = false}) async {
    _discardOnQuit = {};
    if (keepDrafts) return true;
    final discarded = <Document>{};
    final documents = List<Document>.of(_documents);
    final approved = <Document, int>{};
    for (final document in documents) {
      final choice = await _resolveUnsaved(document, prompts);
      if (choice == UnsavedChoice.cancel) return false;
      if (choice == UnsavedChoice.discard) discarded.add(document);
      approved[document] = document.revision;
    }
    // Earlier tabs may have changed while a later file was being saved.
    final approvedAll = _isUnchanged(documents) &&
        approved.entries.every((entry) => entry.key.revision == entry.value);
    if (approvedAll) _discardOnQuit = discarded;
    return approvedAll;
  }

  bool _isUnchanged(List<Document> snapshot) {
    if (snapshot.length != _documents.length) return false;
    for (var i = 0; i < snapshot.length; i++) {
      if (snapshot[i] != _documents[i]) return false;
    }
    return true;
  }

  Map<String, dynamic> exportSession({bool quitting = false}) {
    final included = _documents.where((document) =>
        !(quitting && _discardOnQuit.contains(document) && document.path == null)).toList();
    return {
      'version': 1,
      'active': included.indexOf(active).clamp(0, included.length).toInt(),
      'documents': [
        for (final document in included)
          {
            'path': document.path,
            'encoding': quitting && _discardOnQuit.contains(document)
                ? document.savedEncoding.name : document.encoding.name,
            'diskEncoding': document.savedEncoding.name,
            if (document.isDirty && !(quitting && _discardOnQuit.contains(document)))
              'draft': document.text,
            'base': document.selection.base,
            'extent': document.selection.extent,
          },
      ],
    };
  }

  Future<List<String>> restoreSession(Map<String, dynamic> snapshot) async {
    final warnings = <String>[];
    if (_disposed) return warnings;
    if (_documents.length != 1 || active.path != null || active.isDirty ||
        active.text.isNotEmpty) {
      return ['The saved session was not restored because editing has already started.'];
    }
    if (snapshot['version'] != 1 || snapshot['documents'] is! List) {
      return ['The saved session has an unsupported format.'];
    }
    final initial = List<Document>.of(_documents);
    final initialRevision = active.revision;
    final restored = <Document>[];
    final originalIndices = <int>[];
    final records = snapshot['documents'] as List;
    for (var index = 0; index < records.length; index++) {
      final record = records[index];
      if (record is! Map || record['path'] != null && record['path'] is! String) {
        warnings.add('An invalid saved tab was skipped.');
        continue;
      }
      TextEncoding parseEncoding(dynamic name) => TextEncoding.values.firstWhere(
        (encoding) => encoding.name == name,
        orElse: () => TextEncoding.utf8,
      );
      final path = record['path'] as String?;
      final encoding = parseEncoding(record['encoding']);
      final diskEncoding = parseEncoding(record['diskEncoding']);
      final draft = record['draft'] is String ? record['draft'] as String : null;
      Document document;
      var missing = false;
      if (path != null) {
        try {
          final bytes = await _storage.read(path);
          document = Document(
            text: diskEncoding.decode(bytes), path: path, encoding: diskEncoding,
          );
        } catch (_) {
          warnings.add('Could not reopen $path.');
          if (draft == null) continue;
          document = Document();
          missing = true;
        }
      } else { document = Document(); }
      document.encoding = encoding;
      if (draft != null) document.text = draft;
      if (missing) document.markExternalChange();
      document.selection = DocumentSelection(
        record['base'] is int ? record['base'] as int : 0,
        record['extent'] is int ? record['extent'] as int : 0,
      ).clampTo(document.text.length);
      restored.add(document);
      originalIndices.add(index);
    }
    if (_disposed || !_isUnchanged(initial) || active.revision != initialRevision) {
      for (final document in restored) { document.dispose(); }
      return ['The saved session was not restored because editing has already started.'];
    }
    if (restored.isEmpty) return warnings;
    for (final document in _documents) {
      document.removeListener(notifyListeners);
      document.dispose();
    }
    _documents.clear();
    for (final document in restored) { _attach(document); }
    final savedActive = snapshot['active'];
    final activeIndex = originalIndices.indexOf(savedActive is int ? savedActive : 0);
    _activeIndex = activeIndex < 0 ? 0 : activeIndex;
    notifyListeners();
    return warnings;
  }

  @override
  void dispose() {
    _disposed = true;
    for (final document in _documents) {
      document.removeListener(notifyListeners);
      document.dispose();
    }
    _documents.clear();
    super.dispose();
  }
}
