import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_notepad/domain/document_selection.dart';
import 'package:simple_notepad/presentation/editor/editor_text_controller.dart';

import '../helpers/editor_harness.dart';

void main() {
  testWidgets('Ctrl+H replaces only the active tab and Escape closes search',
      (tester) async {
    final harness = EditorHarness();
    final first = harness.workspace.active..text = 'cat cat';
    final second = harness.workspace.newDocument()..text = 'cat stays';
    harness.workspace.select(0);
    await harness.pump(tester);
    final controller = editorController(tester);
    await shortcut(tester, LogicalKeyboardKey.keyH, control: true);
    await tester.enterText(find.byKey(const ValueKey('find-query')), 'cat');
    await tester.pump();
    expect(find.text('0 of 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Next match (Enter)'));
    await tester.pump();
    expect(find.text('1 of 2'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('replace-text')), 'dog');
    await tester.tap(find.text('Replace all'));
    await tester.pump();
    expect(first.text, 'dog dog');
    expect(second.text, 'cat stays');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('find-query')), findsNothing);
    expect(controller.query, '');
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('finding an offscreen match reveals it without taking search focus',
      (tester) async {
    final harness = EditorHarness();
    harness.workspace.active.edit(
      '${List.filled(300, 'ordinary line').join('\n')}\nneedle', const DocumentSelection(0, 0));
    await harness.pump(tester);
    final editor = tester.widget<TextField>(find.byType(TextField));
    final controller = editor.controller! as EditorTextController;
    expect(editor.scrollController!.offset, 0);
    await shortcut(tester, LogicalKeyboardKey.keyF, control: true);
    final query = find.byKey(const ValueKey('find-query'));
    await tester.enterText(query, 'needle');
    await tester.pump();
    final findFocus = tester.widget<TextField>(query).focusNode!;
    controller.selectMatch();
    await tester.pumpAndSettle();
    expect(findFocus.hasFocus, isTrue);
    expect(editor.scrollController!.offset, greaterThan(0));
    final editable = tester.state<EditableTextState>(
      find.descendant(of: find.byKey(editor.key!), matching: find.byType(EditableText)),
    );
    final caret = editable.renderEditable.getLocalRectForCaret(
      TextPosition(offset: controller.selection.extentOffset),
    );
    expect(caret.top, greaterThanOrEqualTo(0));
    expect(caret.bottom, lessThanOrEqualTo(editable.renderEditable.size.height));
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('Ctrl+F exposes find without replacement fields', (tester) async {
    final harness = EditorHarness();
    await harness.pump(tester);
    await shortcut(tester, LogicalKeyboardKey.keyF, control: true);
    expect(find.byKey(const ValueKey('find-query')), findsOneWidget);
    expect(find.byKey(const ValueKey('replace-text')), findsNothing);
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 30)));
}
