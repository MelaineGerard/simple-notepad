import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_notepad/application/settings_service.dart';
import 'package:simple_notepad/domain/editor_settings.dart';
import 'package:simple_notepad/presentation/pages/home.dart';
import 'package:simple_notepad/presentation/partials/editor_settings_dialog.dart';
import 'package:simple_notepad/presentation/partials/editor_status_bar.dart';
import 'package:yaru/yaru.dart';

import '../helpers/fakes.dart';

void main() {
  testWidgets('counter follows typing, replacement and clearing', (tester) async {
    final controller = TextEditingController();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TextField(controller: controller),
        bottomNavigationBar: EditorStatusBar(textController: controller),
      ),
    ));
    expect(find.text('Words: 0'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'hello world');
    await tester.pump();
    expect(find.text('Words: 2'), findsOneWidget);
    expect(find.text('Characters: 11'), findsOneWidget);
    controller.text = 'opened\nfile\n';
    await tester.pump();
    expect(find.text('Lines: 3'), findsOneWidget);
    controller.clear();
    await tester.pump();
    expect(find.text('Characters: 0'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  testWidgets('settings apply the editor font immediately and persist it', (tester) async {
    final repository = MemorySettingsRepository();
    final settings = SettingsService(repository);
    final controller = TextEditingController(text: 'Text stays intact');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: HomePage(
          settings: settings,
          constraints: const BoxConstraints(maxHeight: 400),
          textController: controller,
        ),
        floatingActionButton: Builder(builder: (context) => TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => EditorSettingsDialog(settings: settings),
          ),
          child: const Text('Settings'),
        )),
      ),
    ));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<EditorFont>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monospace').last);
    await tester.pumpAndSettle();
    expect(settings.current.editorFont, EditorFont.monospace);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.style?.fontFamily, 'monospace');
    expect(controller.text, 'Text stays intact');
    expect(repository.settings.editorFont, EditorFont.monospace);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
    settings.dispose();
  });

  testWidgets('document text starts at the top of the editor with the Yaru theme', (tester) async {
    final settings = SettingsService(MemorySettingsRepository());
    final controller = TextEditingController(text: 'First line');
    final focusNode = FocusNode();
    await tester.pumpWidget(MaterialApp(
      theme: yaruLight,
      home: Scaffold(body: HomePage(
        settings: settings,
        constraints: const BoxConstraints(maxHeight: 500),
        textController: controller, focusNode: focusNode, autofocus: false,
      )),
    ));
    Offset textOrigin() {
      final editable = tester.state<EditableTextState>(find.byType(EditableText)).renderEditable;
      return editable.localToGlobal(
        editable.getLocalRectForCaret(const TextPosition(offset: 0)).topLeft);
    }
    final unfocused = textOrigin();
    expect(unfocused.dy, lessThan(40));
    focusNode.requestFocus();
    await tester.pumpAndSettle();
    expect(textOrigin(), unfocused, reason: 'focus changes must not move the document');
    controller.clear();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Write something... ')).dy, lessThan(40), reason: 'hint');
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
    focusNode.dispose();
    settings.dispose();
  });

  testWidgets('status bar wraps at narrow widths without overflow', (tester) async {
    tester.view.physicalSize = const Size(280, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = TextEditingController(text: 'narrow window');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        bottomNavigationBar: EditorStatusBar(textController: controller),
      ),
    ));
    expect(tester.takeException(), isNull);
    expect(find.text('Words: 2'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
