import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_notepad/application/document_workspace.dart';
import 'package:simple_notepad/application/session_recovery.dart';
import 'package:simple_notepad/application/settings_service.dart';
import 'package:simple_notepad/domain/editor_settings.dart';
import 'package:simple_notepad/presentation/editor/editor_text_controller.dart';
import 'package:simple_notepad/presentation/layout.dart';

import 'fakes.dart';

/// The whole interface, wired to in-memory adapters.
class EditorHarness {
  final MemoryStore store;
  final MemorySessionRepository? sessions;
  final SettingsService settings;
  final printer = RecordingPrinter();
  final window = FakeWindow();
  late final DocumentWorkspace workspace = store.workspace();

  EditorHarness({MemoryStore? store, this.sessions, EditorSettings initial = const EditorSettings()})
      : store = store ?? MemoryStore(),
        settings = SettingsService(MemorySettingsRepository(initial));

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: AppLayout(
      workspace: workspace,
      settings: settings,
      printer: printer,
      window: window,
      recovery: sessions == null ? null : SessionRecovery(
        workspace: workspace, settings: settings, repository: sessions!,
      ),
    )));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsNothing,
      reason: 'Session startup must complete before animations are settled');
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    workspace.dispose();
    settings.dispose();
  }
}

Future<void> shortcut(WidgetTester tester, LogicalKeyboardKey key,
    {bool control = false, bool shift = false}) async {
  if (control) await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyEvent(key);
  if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  if (control) await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

/// Controller of the visible editor, when no search field is shown.
EditorTextController editorController(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller! as EditorTextController;
