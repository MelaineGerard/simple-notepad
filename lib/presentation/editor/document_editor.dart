import 'package:material_ui/material_ui.dart';
import 'package:simple_notepad/application/settings_service.dart';
import 'package:simple_notepad/domain/document.dart';
import 'package:simple_notepad/domain/document_selection.dart';
import 'package:simple_notepad/presentation/editor/editor_text_controller.dart';

/// Flutter editing state of one open document: controller, undo history and
/// focus. Text and selection are mirrored both ways with the [Document].
class DocumentEditor {
  final Document document;
  final EditorTextController textController;
  final UndoHistoryController undoController = UndoHistoryController();
  final FocusNode focusNode = FocusNode();

  DocumentEditor(this.document, SettingsService settings)
      : textController = EditorTextController(
          text: document.text,
          path: document.path,
          syntaxHighlighting: () => settings.current.syntaxHighlighting,
        ) {
    _readDocument();
    document.addListener(_readDocument);
    textController.addListener(_writeDocument);
  }

  void _readDocument() {
    textController.filePath = document.path;
    final selection = document.selection;
    if (textController.text != document.text) {
      textController.value = TextEditingValue(
        text: document.text, selection: _toTextSelection(selection),
      );
    } else if (_toDocumentSelection(textController.selection) != selection) {
      textController.selection = _toTextSelection(selection);
    }
  }

  void _writeDocument() => document.edit(
        textController.text, _toDocumentSelection(textController.selection));

  static TextSelection _toTextSelection(DocumentSelection selection) =>
      TextSelection(baseOffset: selection.base, extentOffset: selection.extent);

  static DocumentSelection _toDocumentSelection(TextSelection selection) =>
      DocumentSelection(selection.baseOffset, selection.extentOffset);

  void dispose() {
    document.removeListener(_readDocument);
    textController.removeListener(_writeDocument);
    textController.dispose();
    undoController.dispose();
    focusNode.dispose();
  }
}
