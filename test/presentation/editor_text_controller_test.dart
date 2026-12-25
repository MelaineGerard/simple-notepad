import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_notepad/presentation/editor/editor_text_controller.dart';

EditorTextController controllerFor(String text, {String? path}) =>
    EditorTextController(text: text, path: path, syntaxHighlighting: () => true);

void main() {
  test('literal queries, case matching and navigation wrap in both directions', () {
    final controller = controllerFor('cat Cat cat .+');
    controller.search('cat');
    expect(controller.matches.length, 3);
    controller.selectMatch();
    expect(controller.selection, const TextSelection(baseOffset: 0, extentOffset: 3));
    controller.selectMatch(backwards: true);
    expect(controller.selection, const TextSelection(baseOffset: 8, extentOffset: 11));
    controller.selectMatch();
    expect(controller.selection.start, 0);
    controller.search('cat', caseSensitive: true);
    expect(controller.matches.length, 2);
    controller.search('.+');
    expect(controller.matches.single.start, 12);
    controller.dispose();
  });

  test('replacement is literal and scoped to the current document', () {
    final controller = controllerFor('cat Cat cat');
    controller.search('cat');
    expect(controller.replaceOne('dog'), isTrue);
    expect(controller.text, 'dog Cat cat');
    expect(controller.replaceAll(r'$'), 2);
    expect(controller.text, r'dog $ $');
    controller.search('');
    expect(controller.replaceAll('ignored'), 0);
    expect(controller.text, r'dog $ $');
    controller.dispose();
  });

  test('replace all uses the original ranges even if replacement contains query', () {
    final controller = controllerFor('aaa 🐧');
    controller.search('a');
    expect(controller.replaceAll('aa'), 3);
    expect(controller.text, 'aaaaaa 🐧');
    controller.search('🐧');
    expect(controller.replaceOne('é'), isTrue);
    expect(controller.text, 'aaaaaa é');
    controller.dispose();
  });

  testWidgets('highlighting and IME composition preserve exact text and selection', (tester) async {
    final controller = controllerFor('const text = "café 🐧";', path: '/file.js');
    controller.search('café');
    controller.selection = const TextSelection.collapsed(offset: 3);
    late TextSpan span;
    Future<void> render() => tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      span = controller.buildTextSpan(context: context,
        style: const TextStyle(fontSize: 14), withComposing: true);
      return Text.rich(span);
    })));
    await render();
    expect(span.children!.length, greaterThan(1), reason: 'syntax and matches are styled');
    expect(span.toPlainText(), controller.text);
    expect(controller.selection.extentOffset, 3);
    controller.value = controller.value.copyWith(composing: const TextRange(start: 0, end: 5));
    await render();
    expect(span.toPlainText(), controller.text);
    expect(controller.value.composing, const TextRange(start: 0, end: 5));
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
