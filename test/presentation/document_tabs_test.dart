import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/editor_harness.dart';

void main() {
  testWidgets('tab close prompts and Cancel preserves text; Discard closes only one',
      (tester) async {
    final harness = EditorHarness();
    final workspace = harness.workspace;
    final first = workspace.active;
    await harness.pump(tester);
    await tester.enterText(find.byType(TextField), 'first draft');
    await shortcut(tester, LogicalKeyboardKey.keyT, control: true);
    expect(workspace.documents.length, 2);
    await tester.enterText(find.byType(TextField), 'second draft');
    await shortcut(tester, LogicalKeyboardKey.keyW, control: true);
    expect(find.text('Save changes to “second draft”?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(workspace.documents.length, 2);
    expect(workspace.active.text, 'second draft');
    await shortcut(tester, LogicalKeyboardKey.keyW, control: true);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(workspace.documents.length, 1);
    expect(workspace.active, first);
    expect(first.text, 'first draft');
    expect(editorController(tester).text, 'first draft');
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('mouse tab close uses the filename dialog and respects Save As cancel',
      (tester) async {
    final harness = EditorHarness();
    await harness.pump(tester);
    await tester.enterText(find.byType(TextField), 'draft');
    await tester.pump();
    await tester.tap(find.byTooltip('Close draft'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('File name'), findsOneWidget);
    expect(find.text('Choose folder'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(harness.workspace.active.text, 'draft');
    expect(harness.workspace.active.isDirty, isTrue);
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('Ctrl+Q uses unsaved confirmation before invoking window destruction',
      (tester) async {
    final harness = EditorHarness();
    await harness.pump(tester);
    await tester.enterText(find.byType(TextField), 'keep this');
    await shortcut(tester, LogicalKeyboardKey.keyQ, control: true);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(harness.window.destroyed, isFalse);
    expect(harness.workspace.active.text, 'keep this');
    await shortcut(tester, LogicalKeyboardKey.keyQ, control: true);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(harness.window.destroyed, isTrue);
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('a native close request goes through the same confirmation', (tester) async {
    final harness = EditorHarness();
    await harness.pump(tester);
    await tester.enterText(find.byType(TextField), 'keep this');
    harness.window.closeHandler!();
    await tester.pumpAndSettle();
    expect(find.text('Save changes to “keep this”?'), findsOneWidget);
    expect(harness.window.destroyed, isFalse);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(harness.window.destroyed, isTrue);
    await harness.close(tester);
    expect(harness.window.closeHandler, isNull);
  }, timeout: const Timeout(Duration(seconds: 30)));
}
