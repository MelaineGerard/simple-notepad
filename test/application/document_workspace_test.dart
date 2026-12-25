import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:simple_notepad/application/ports/user_prompts.dart';
import 'package:simple_notepad/domain/document_selection.dart';
import 'package:simple_notepad/domain/text_encoding.dart';

import '../helpers/fakes.dart';

class PausedReadStore extends MemoryStore {
  final ready = Completer<void>();

  @override
  Future<Uint8List> read(String path) async {
    await ready.future;
    return super.read(path);
  }
}

void main() {
  test('each tab owns text, path and encoding', () {
    final workspace = MemoryStore().workspace();
    final first = workspace.active..text = 'first';
    final second = workspace.newDocument()
      ..text = 'second'
      ..encoding = TextEncoding.latin1;
    workspace.select(0);
    expect(workspace.active, first);
    expect(first.text, 'first');
    expect(first.encoding, TextEncoding.utf8);
    expect(second.text, 'second');
    workspace.dispose();
  });

  test('cancel and cancelled Save As preserve a dirty tab', () async {
    final workspace = MemoryStore().workspace();
    final document = workspace.active..text = 'draft';
    expect(await workspace.close(document, ScriptedPrompts()), isFalse);
    expect(await workspace.close(document, ScriptedPrompts.answering(UnsavedChoice.save)), isFalse);
    expect(await workspace.save(document, ScriptedPrompts(cancelFileName: true)), isFalse);
    expect(workspace.active, document);
    expect(document.isDirty, isTrue);
    workspace.dispose();
  });

  test('successful save precedes closing and flushes the selected encoding', () async {
    final store = MemoryStore()..savePath = '/draft.txt';
    final workspace = store.workspace();
    workspace.active..text = 'café'..encoding = TextEncoding.latin1;
    expect(await workspace.close(workspace.active, ScriptedPrompts.answering(UnsavedChoice.save)), isTrue);
    expect(store.files['/draft.txt'], [99, 97, 102, 233]);
    expect(workspace.active.text, '');
    expect(workspace.active.isDirty, isFalse);
    workspace.dispose();
  });

  test('an existing destination is only replaced once confirmed', () async {
    final store = MemoryStore()
      ..savePath = '/file.txt'
      ..files['/file.txt'] = TextEncoding.utf8.encode('original');
    final workspace = store.workspace();
    final document = workspace.active..text = 'replacement';
    final refused = ScriptedPrompts();
    expect(await workspace.save(document, refused), isFalse);
    expect(refused.suggestions, ['untitled.txt']);
    expect(TextEncoding.utf8.decode(store.files['/file.txt']!), 'original');
    expect(document.isDirty, isTrue);
    expect(await workspace.save(document, ScriptedPrompts(overwrite: true)), isTrue);
    expect(TextEncoding.utf8.decode(store.files['/file.txt']!), 'replacement');
    expect(document.path, '/file.txt');
    workspace.dispose();
  });

  test('write failure keeps every document and its unsaved state', () async {
    final store = MemoryStore()..savePath = '/draft.txt'..failWrites = true;
    final workspace = store.workspace();
    final document = workspace.active..text = 'draft';
    await expectLater(
      workspace.close(document, ScriptedPrompts.answering(UnsavedChoice.save)), throwsStateError);
    expect(workspace.documents, [document]);
    expect(document.isDirty, isTrue);
    workspace.dispose();
  });

  test('quit cancellation never removes previously accepted tabs', () async {
    final workspace = MemoryStore().workspace();
    final first = workspace.active..text = 'first';
    final second = workspace.newDocument()..text = 'second';
    expect(await workspace.canQuit(ScriptedPrompts(onUnsaved: (document) =>
        document == first ? UnsavedChoice.discard : UnsavedChoice.cancel)), isFalse);
    expect(workspace.documents, [first, second]);
    workspace.dispose();
  });

  test('editing during a write does not mark the newer text as saved', () async {
    final store = MemoryStore()..files['/file.txt'] = TextEncoding.utf8.encode('before');
    final workspace = store.workspace();
    final document = await workspace.openPath('/file.txt');
    document.text = 'snapshot';
    store.pendingWrite = Completer<void>();
    final saving = workspace.save(document, ScriptedPrompts());
    await Future<void>.delayed(Duration.zero);
    document.text = 'newer';
    store.pendingWrite!.complete();
    expect(await saving, isTrue);
    expect(TextEncoding.utf8.decode(store.files['/file.txt']!), 'snapshot');
    expect(document.isDirty, isTrue);
    workspace.dispose();
  });

  test('quit rechecks earlier tabs after another asynchronous save', () async {
    final store = MemoryStore()..savePath = '/second.txt';
    final workspace = store.workspace();
    final first = workspace.active;
    final second = workspace.newDocument()..text = 'save me';
    store.pendingWrite = Completer<void>();
    final quitting = workspace.canQuit(ScriptedPrompts.answering(UnsavedChoice.save));
    await Future<void>.delayed(Duration.zero);
    first.text = 'typed during the later save';
    store.pendingWrite!.complete();
    expect(await quitting, isFalse);
    expect(workspace.documents, [first, second]);
    expect(first.isDirty, isTrue);
    workspace.dispose();
  });

  test('strict conversion failure leaves disk untouched', () async {
    final store = MemoryStore()..savePath = '/file.txt';
    final workspace = store.workspace();
    workspace.active..text = 'café'..encoding = TextEncoding.ascii;
    await expectLater(
      workspace.save(workspace.active, ScriptedPrompts()), throwsA(isA<ArgumentError>()));
    expect(store.files, isEmpty);
    expect(workspace.active.isDirty, isTrue);
    workspace.dispose();
  });

  test('opening a file creates a tab and reopening selects the existing tab', () async {
    final store = MemoryStore()..files['/file.txt'] = TextEncoding.utf16be.encode('hello 🐧');
    final workspace = store.workspace();
    final document = await workspace.openPath('/file.txt');
    expect(document.text, 'hello 🐧');
    expect(document.encoding, TextEncoding.utf16be);
    expect(workspace.documents.length, 2);
    expect(await workspace.openPath('/file.txt'), document);
    expect(workspace.documents.length, 2);
    workspace.dispose();
  });

  test('decoding failure does not remove or replace an open draft', () async {
    final store = MemoryStore()..files['/legacy.txt'] = Uint8List.fromList([0xe9]);
    final workspace = store.workspace();
    final original = workspace.active..text = 'keep me';
    await expectLater(workspace.openPath('/legacy.txt'), throwsFormatException);
    expect(workspace.documents, [original]);
    final legacy = await workspace.openPath('/legacy.txt', encoding: TextEncoding.latin1);
    expect(legacy.text, 'é');
    workspace.dispose();
  });

  test('session restores file tabs, unsaved drafts, selected tab, cursor and encoding', () async {
    final files = MemoryStore()..files['/one.txt'] = TextEncoding.utf16be.encode('on disk');
    final workspace = files.workspace();
    final document = await workspace.openPath('/one.txt');
    document
      ..text = 'café draft'
      ..encoding = TextEncoding.latin1
      ..selection = const DocumentSelection(2, 5);
    workspace.newDocument().text = 'untitled draft';
    workspace.select(1);
    final snapshot = workspace.exportSession();
    final restored = files.workspace();
    expect(await restored.restoreSession(snapshot), isEmpty);
    expect(restored.documents.length, 3);
    expect(restored.active.path, '/one.txt');
    expect(restored.active.text, 'café draft');
    expect(restored.active.encoding, TextEncoding.latin1);
    expect(restored.active.savedEncoding, TextEncoding.utf16be);
    expect(restored.active.isDirty, isTrue);
    expect(restored.active.selection, const DocumentSelection(2, 5));
    expect(restored.documents.last.text, 'untitled draft');
    expect(TextEncoding.utf16be.decode(files.files['/one.txt']!), 'on disk');
    restored.dispose();
    workspace.dispose();
  });

  test('missing files warn, drafts survive as unsaved documents and cursor is clamped', () async {
    final workspace = MemoryStore().workspace();
    final warnings = await workspace.restoreSession({
      'version': 1, 'active': 1,
      'documents': [
        {'path': '/missing-clean.txt', 'encoding': 'utf8', 'diskEncoding': 'utf8'},
        {'path': '/missing-draft.txt', 'encoding': 'utf8', 'diskEncoding': 'utf8',
          'draft': 'recovered', 'base': 999, 'extent': -1},
      ],
    });
    expect(warnings.length, 2);
    expect(workspace.documents.length, 1);
    expect(workspace.active.path, isNull);
    expect(workspace.active.isDirty, isTrue);
    expect(workspace.active.text, 'recovered');
    expect(workspace.active.selection, const DocumentSelection(9, 0));
    workspace.dispose();
  });

  test('restoration never replaces edits started while disk reads were pending', () async {
    final files = PausedReadStore()..files['/one.txt'] = TextEncoding.utf8.encode('disk');
    final workspace = files.workspace();
    final original = workspace.active;
    final restoring = workspace.restoreSession({
      'version': 1, 'active': 0,
      'documents': [{'path': '/one.txt', 'encoding': 'utf8', 'diskEncoding': 'utf8'}],
    });
    original.text = 'typed now';
    files.ready.complete();
    expect(await restoring, isNotEmpty);
    expect(workspace.documents, [original]);
    expect(original.text, 'typed now');
    workspace.dispose();
  });

  test('explicit quit discard removes drafts from the final session only', () async {
    final files = MemoryStore()..files['/saved.txt'] = TextEncoding.utf8.encode('original');
    final workspace = files.workspace();
    workspace.active.text = 'discard untitled';
    final saved = await workspace.openPath('/saved.txt');
    saved.text = 'discard file edits';
    expect(workspace.exportSession()['documents'][0]['draft'], 'discard untitled');
    expect(await workspace.canQuit(ScriptedPrompts.answering(UnsavedChoice.discard)), isTrue);
    final session = workspace.exportSession(quitting: true);
    expect(session['documents'].length, 1);
    expect(session['documents'][0].containsKey('draft'), isFalse);
    final restored = files.workspace();
    await restored.restoreSession(session);
    expect(restored.active.text, 'original');
    expect(restored.active.isDirty, isFalse);
    restored.dispose();
    workspace.dispose();
  });

  test('quitting with kept drafts never asks and forgets earlier discards', () async {
    final files = MemoryStore()..files['/saved.txt'] = TextEncoding.utf8.encode('original');
    final workspace = files.workspace();
    workspace.active.text = 'untitled draft';
    (await workspace.openPath('/saved.txt')).text = 'edited file';
    // A quit that was approved but could not complete.
    expect(await workspace.canQuit(ScriptedPrompts.answering(UnsavedChoice.discard)), isTrue);
    expect(await workspace.canQuit(
      ScriptedPrompts(onUnsaved: (_) => fail('must not ask')), keepDrafts: true), isTrue);
    final restored = files.workspace();
    await restored.restoreSession(workspace.exportSession(quitting: true));
    expect(restored.documents.map((document) => document.text), ['untitled draft', 'edited file']);
    expect(restored.documents.every((document) => document.isDirty), isTrue);
    expect(TextEncoding.utf8.decode(files.files['/saved.txt']!), 'original');
    restored.dispose();
    workspace.dispose();
  });

  test('unsupported session formats leave the current document intact', () async {
    final workspace = MemoryStore().workspace();
    final original = workspace.active;
    expect(await workspace.restoreSession({'version': 99}), isNotEmpty);
    expect(workspace.active, original);
    workspace.dispose();
  });
}
