import 'package:flutter_test/flutter_test.dart';
import 'package:simple_notepad/domain/document.dart';

void main() {
  test('a document without a file is named after its first words', () {
    final document = Document();
    expect(document.name, 'Untitled');
    document.text = ' \n\t\n';
    expect(document.name, 'Untitled');
    document.text = '\n  Buy\tmilk  \r\nand bread';
    expect(document.name, 'Buy milk');
  });

  test('long titles are cut between user-perceived characters', () {
    expect(Document(text: 'a' * 30).name, 'a' * 30);
    expect(Document(text: 'a' * 31).name, '${'a' * 30}…');
    expect(Document(text: '👩‍👩‍👧' * 100).name, '${'👩‍👩‍👧' * 30}…');
  });

  test('a file keeps its own name', () {
    expect(Document(text: 'first line', path: '/notes/todo.txt').name, 'todo.txt');
  });
}
