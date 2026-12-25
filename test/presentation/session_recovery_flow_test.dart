import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_notepad/domain/editor_settings.dart';
import 'package:simple_notepad/presentation/partials/editor_settings_dialog.dart';

import '../helpers/editor_harness.dart';
import '../helpers/fakes.dart';

void main() {
  for (final original in ['broken JSON containing my draft',
      '{"version":999,"documents":[{"draft":"important future draft"}]}']) {
    testWidgets('invalid recovery data is backed up before any replacement: $original',
        (tester) async {
      final sessions = MemorySessionRepository(original);
      final harness = EditorHarness(sessions: sessions);
      await harness.pump(tester);
      expect(find.textContaining('Its recovery data was backed up'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(sessions.backups, contains(original));
      await harness.close(tester);
    }, timeout: const Timeout(Duration(seconds: 30)));
  }

  testWidgets('a saved draft is shown in the editor and stays unsaved', (tester) async {
    final harness = EditorHarness(sessions: MemorySessionRepository(jsonEncode({
      'version': 1, 'active': 0,
      'documents': [{'path': null, 'encoding': 'utf8', 'diskEncoding': 'utf8',
        'draft': 'recovered draft', 'base': 3, 'extent': 5}],
    })));
    await harness.pump(tester);
    final controller = editorController(tester);
    expect(controller.text, 'recovered draft');
    expect(controller.selection, const TextSelection(baseOffset: 3, extentOffset: 5));
    expect(harness.workspace.active.isDirty, isTrue);
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('backup failure keeps original recovery data and pauses replacement',
      (tester) async {
    final sessions = MemorySessionRepository('unreadable original')..failPreserve = true;
    final harness = EditorHarness(sessions: sessions);
    await harness.pump(tester);
    await tester.enterText(find.byType(TextField), 'new editing still works');
    await tester.pump(const Duration(milliseconds: 400));
    expect(sessions.data, 'unreadable original');
    expect(sessions.writes, isEmpty);
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('a failed recovery write warns once until a write succeeds', (tester) async {
    final sessions = MemorySessionRepository()..failWrites = true;
    final harness = EditorHarness(sessions: sessions);
    await harness.pump(tester);
    await tester.enterText(find.byType(TextField), 'draft');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.textContaining('Session recovery could not be saved'), findsOneWidget);
    expect(harness.workspace.active.text, 'draft');
    sessions.failWrites = false;
    await tester.enterText(find.byType(TextField), 'draft again');
    await tester.pump(const Duration(milliseconds: 400));
    expect(jsonDecode(sessions.data!)['documents'][0]['draft'], 'draft again');
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('disabled session restore clears old recovery data', (tester) async {
    final sessions = MemorySessionRepository('previous data');
    final harness = EditorHarness(
      sessions: sessions, initial: const EditorSettings(restoreSession: false));
    await harness.pump(tester);
    expect(sessions.data, isNull);
    expect(harness.workspace.active.text, '');
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('quit flush excludes explicitly discarded untitled drafts', (tester) async {
    final sessions = MemorySessionRepository();
    final harness = EditorHarness(sessions: sessions);
    await harness.pump(tester);
    await tester.enterText(find.byType(TextField), 'discard me');
    await shortcut(tester, LogicalKeyboardKey.keyQ, control: true);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(harness.window.destroyed, isTrue);
    expect(jsonDecode(sessions.data!)['documents'], isEmpty);
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('queued recovery writes keep the latest document after a slow write', (tester) async {
    final sessions = MemorySessionRepository()..firstWrite = Completer<void>();
    final harness = EditorHarness(sessions: sessions);
    await harness.pump(tester);
    await tester.enterText(find.byType(TextField), 'first');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField), 'latest');
    await tester.pump(const Duration(milliseconds: 400));
    sessions.firstWrite!.complete();
    await tester.pumpAndSettle();
    expect(jsonDecode(sessions.data!)['documents'][0]['draft'], 'latest');
    expect(sessions.writes.length, greaterThanOrEqualTo(2));
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('quitting without confirmation keeps the draft for the next session', (tester) async {
    final sessions = MemorySessionRepository();
    const initial = EditorSettings(confirmOnQuit: false);
    final harness = EditorHarness(sessions: sessions, initial: initial);
    await harness.pump(tester);
    await tester.enterText(find.byType(TextField), 'keep me');
    harness.window.closeHandler!();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(harness.window.destroyed, isTrue);
    await harness.close(tester);

    final next = EditorHarness(sessions: sessions, initial: initial);
    await next.pump(tester);
    expect(editorController(tester).text, 'keep me');
    expect(find.text('• keep me'), findsOneWidget);
    await shortcut(tester, LogicalKeyboardKey.keyW, control: true);
    expect(find.text('Save changes to “keep me”?'), findsOneWidget, reason: 'closing a tab still asks');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await next.close(tester);
  }, timeout: const Timeout(Duration(seconds: 30)));

  for (final (reason, sessions, restoreSession) in [
    ('session restore is disabled', MemorySessionRepository(), false),
    ('recovery is paused', MemorySessionRepository('unreadable')..failPreserve = true, true),
    ('there is no recovery', null, true),
  ]) {
    testWidgets('quitting still asks when $reason', (tester) async {
      final harness = EditorHarness(sessions: sessions,
        initial: EditorSettings(confirmOnQuit: false, restoreSession: restoreSession));
      await harness.pump(tester);
      await tester.enterText(find.byType(TextField), 'at risk');
      await shortcut(tester, LogicalKeyboardKey.keyQ, control: true);
      expect(find.text('Save changes to “at risk”?'), findsOneWidget);
      expect(harness.window.destroyed, isFalse);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await harness.close(tester);
    }, timeout: const Timeout(Duration(seconds: 30)));
  }

  testWidgets('a failed final write keeps the window open when quitting without confirmation',
      (tester) async {
    final sessions = MemorySessionRepository()..failWrites = true;
    final harness = EditorHarness(
      sessions: sessions, initial: const EditorSettings(confirmOnQuit: false));
    await harness.pump(tester);
    await tester.enterText(find.byType(TextField), 'at risk');
    await shortcut(tester, LogicalKeyboardKey.keyQ, control: true);
    expect(find.text('Could not complete the action'), findsOneWidget);
    expect(harness.window.destroyed, isFalse);
    expect(harness.workspace.active.text, 'at risk');
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('the quit confirmation switch follows session restore', (tester) async {
    final harness = EditorHarness();
    await harness.pump(tester);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: EditorSettingsDialog(settings: harness.settings))));
    final tile = find.widgetWithText(SwitchListTile, 'Ask to save before quitting');
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(harness.settings.current.confirmOnQuit, isFalse);
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);
    await harness.settings.changeRestoreSession(false);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
    expect(tester.widget<SwitchListTile>(tile).onChanged, isNull);
    await harness.close(tester);
  }, timeout: const Timeout(Duration(seconds: 30)));
}
