import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_notepad/application/settings_service.dart';
import 'package:simple_notepad/domain/document.dart';
import 'package:simple_notepad/domain/document_selection.dart';
import 'package:simple_notepad/domain/text_encoding.dart';
import 'package:simple_notepad/presentation/editor/document_editor.dart';

import '../helpers/fakes.dart';

void main() {
  late Document document;
  late DocumentEditor editor;

  setUp(() {
    document = Document(text: 'saved', path: '/note.txt')
      ..selection = const DocumentSelection(1, 3);
    editor = DocumentEditor(document, SettingsService(MemorySettingsRepository()));
  });
  tearDown(() => editor.dispose());

  test('typing and cursor moves reach the document, only typing is a revision', () {
    expect(editor.textController.selection, const TextSelection(baseOffset: 1, extentOffset: 3));
    final revision = document.revision;
    editor.textController.selection = const TextSelection.collapsed(offset: 2);
    expect(document.selection, const DocumentSelection(2, 2));
    expect(document.revision, revision);
    expect(document.isDirty, isFalse);
    editor.textController.value = const TextEditingValue(
      text: 'edited', selection: TextSelection.collapsed(offset: 6));
    expect(document.text, 'edited');
    expect(document.revision, revision + 1);
    expect(document.isDirty, isTrue);
  });

  test('document changes reach the controller without losing IME composition', () {
    document.edit('replaced', const DocumentSelection(8, 8));
    expect(editor.textController.text, 'replaced');
    expect(editor.textController.selection, const TextSelection.collapsed(offset: 8));
    const composing = TextEditingValue(
      text: 'replacedn', selection: TextSelection.collapsed(offset: 9),
      composing: TextRange(start: 8, end: 9),
    );
    editor.textController.value = composing;
    document.encoding = TextEncoding.latin1;
    expect(editor.textController.value, composing);
  });

  test('saving under another extension updates the highlighted language', () {
    expect(editor.textController.language, isNull);
    document.markSaved('saved', TextEncoding.utf8, '/note.py');
    expect(editor.textController.language, 'python');
  });
}
