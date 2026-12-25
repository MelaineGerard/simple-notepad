import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_notepad/domain/editor_settings.dart';
import 'package:simple_notepad/domain/text_encoding.dart';
import 'package:simple_notepad/presentation/partials/editor_status_bar.dart';

import '../helpers/editor_harness.dart';
import '../helpers/fakes.dart';

void main() {
  testWidgets('focus mode supports both shortcuts, Escape and mouse exit',
      (tester) async {
    final harness = EditorHarness();
    await harness.pump(tester);
    await tester.enterText(find.byType(TextField), 'Keep this document');
    final controller = editorController(tester);
    controller.selection = const TextSelection(baseOffset: 5, extentOffset: 9);
    await shortcut(tester, LogicalKeyboardKey.f11);
    expect(find.byType(EditorStatusBar), findsNothing);
    expect(find.textContaining('— Simple Notepad'), findsNothing);
    expect(controller.text, 'Keep this document');
    expect(controller.selection, const TextSelection(baseOffset: 5, extentOffset: 9));
    await shortcut(tester, LogicalKeyboardKey.escape);
    expect(find.byType(EditorStatusBar), findsOneWidget);
    await shortcut(tester, LogicalKeyboardKey.keyF, control: true, shift: true);
    expect(find.byType(EditorStatusBar), findsNothing);
    await tester.tap(find.byTooltip('Exit focus mode (Esc)'));
    await tester.pump();
    expect(find.byType(EditorStatusBar), findsOneWidget);
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 20)));

  testWidgets('file shortcuts dispatch distinct commands without editing text',
      (tester) async {
    final store = MemoryStore()
      ..openPath = '/file.txt'
      ..files['/file.txt'] = TextEncoding.utf8.encode('original');
    final harness = EditorHarness(store: store);
    await harness.pump(tester);
    await shortcut(tester, LogicalKeyboardKey.keyO, control: true);
    expect(harness.workspace.active.path, '/file.txt');
    harness.workspace.active.text = 'edited';
    await tester.pump();
    await shortcut(tester, LogicalKeyboardKey.keyS, control: true);
    expect(find.text('File name'), findsNothing);
    expect(TextEncoding.utf8.decode(store.files['/file.txt']!), 'edited');
    await shortcut(tester, LogicalKeyboardKey.keyS, control: true, shift: true);
    expect(find.text('File name'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(harness.printer.printed, isEmpty);
    await shortcut(tester, LogicalKeyboardKey.keyP, control: true);
    expect(harness.printer.printed, ['edited']);
    expect(editorController(tester).text, 'edited');
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 20)));

  testWidgets('a failed save is reported and keeps the document unsaved', (tester) async {
    final store = MemoryStore()
      ..openPath = '/file.txt'
      ..files['/file.txt'] = TextEncoding.utf8.encode('original');
    final harness = EditorHarness(store: store);
    await harness.pump(tester);
    await shortcut(tester, LogicalKeyboardKey.keyO, control: true);
    harness.workspace.active.text = 'edited';
    store.failWrites = true;
    await shortcut(tester, LogicalKeyboardKey.keyS, control: true);
    expect(find.text('Could not complete the action'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(harness.workspace.active.isDirty, isTrue);
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 20)));

  testWidgets('undo redo survives mode and font changes; edits clear redo',
      (tester) async {
    final harness = EditorHarness();
    await harness.pump(tester);
    final field = find.byType(TextField);
    await tester.enterText(field, 'one');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.enterText(field, 'one two');
    await tester.pump(const Duration(milliseconds: 600));
    await shortcut(tester, LogicalKeyboardKey.f11);
    await harness.settings.changeEditorFont(EditorFont.monospace);
    await tester.pump();
    await shortcut(tester, LogicalKeyboardKey.keyZ, control: true);
    expect(editorController(tester).text, 'one');
    expect(harness.workspace.active.text, 'one');
    await shortcut(tester, LogicalKeyboardKey.keyY, control: true);
    expect(editorController(tester).text, 'one two');
    await shortcut(tester, LogicalKeyboardKey.keyZ, control: true);
    await shortcut(tester, LogicalKeyboardKey.keyZ, control: true, shift: true);
    expect(editorController(tester).text, 'one two');
    await shortcut(tester, LogicalKeyboardKey.keyZ, control: true);
    await tester.enterText(field, 'different');
    await tester.pump(const Duration(milliseconds: 600));
    await shortcut(tester, LogicalKeyboardKey.keyY, control: true);
    expect(editorController(tester).text, 'different');
    await shortcut(tester, LogicalKeyboardKey.escape);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    final redo = tester.widget<PopupMenuItem<String>>(
      find.ancestor(of: find.text('Redo'), matching: find.byType(PopupMenuItem<String>)),
    );
    expect(redo.enabled, isFalse);
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 20)));

  testWidgets('each tab keeps its own undo history', (tester) async {
    final harness = EditorHarness();
    await harness.pump(tester);
    await tester.enterText(find.byType(TextField), 'first');
    await tester.pump(const Duration(milliseconds: 600));
    await shortcut(tester, LogicalKeyboardKey.keyT, control: true);
    await tester.enterText(find.byType(TextField), 'second');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.enterText(find.byType(TextField), 'second edit');
    await tester.pump(const Duration(milliseconds: 600));
    await shortcut(tester, LogicalKeyboardKey.keyZ, control: true);
    await shortcut(tester, LogicalKeyboardKey.keyZ, control: true);
    expect(harness.workspace.documents.map((document) => document.text), ['first', 'second']);
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 20)));
}
