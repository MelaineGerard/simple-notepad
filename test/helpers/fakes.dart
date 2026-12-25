import 'dart:async';
import 'dart:typed_data';

import 'package:simple_notepad/application/document_workspace.dart';
import 'package:simple_notepad/application/ports/app_window.dart';
import 'package:simple_notepad/application/ports/document_picker.dart';
import 'package:simple_notepad/application/ports/document_printer.dart';
import 'package:simple_notepad/application/ports/document_storage.dart';
import 'package:simple_notepad/application/ports/session_repository.dart';
import 'package:simple_notepad/application/ports/settings_repository.dart';
import 'package:simple_notepad/application/ports/user_prompts.dart';
import 'package:simple_notepad/domain/document.dart';
import 'package:simple_notepad/domain/editor_settings.dart';

/// In-memory files together with the picker that points at them.
class MemoryStore implements DocumentStorage, DocumentPicker {
  final Map<String, Uint8List> files = {};
  String? openPath;
  String? savePath;
  bool failWrites = false;
  Completer<void>? pendingWrite;

  DocumentWorkspace workspace() => DocumentWorkspace(storage: this, picker: this);

  @override
  Future<String?> pickOpenPath() async => openPath;

  @override
  Future<String?> pickSavePath(String name) async => savePath;

  @override
  Future<bool> exists(String path) async => files.containsKey(path);

  @override
  Future<Uint8List> read(String path) async {
    final bytes = files[path];
    if (bytes == null) throw StateError('Missing file: $path');
    return bytes;
  }

  @override
  Future<void> write(String path, Uint8List bytes) async {
    if (failWrites) throw StateError('Disk full');
    if (pendingWrite != null) await pendingWrite!.future;
    files[path] = Uint8List.fromList(bytes);
  }
}

class ScriptedPrompts implements UserPrompts {
  final FutureOr<UnsavedChoice> Function(Document document) onUnsaved;
  final bool overwrite;
  final bool cancelFileName;
  final List<String> suggestions = [];

  ScriptedPrompts({this.onUnsaved = _cancel, this.overwrite = false, this.cancelFileName = false});
  ScriptedPrompts.answering(UnsavedChoice choice) : this(onUnsaved: (_) => choice);

  static UnsavedChoice _cancel(Document _) => UnsavedChoice.cancel;

  @override
  Future<UnsavedChoice> confirmUnsaved(Document document) async => onUnsaved(document);

  @override
  Future<String?> requestFileName(String suggestion) async {
    suggestions.add(suggestion);
    return cancelFileName ? null : suggestion;
  }

  @override
  Future<bool> confirmOverwrite(String path) async => overwrite;
}

class MemorySettingsRepository implements SettingsRepository {
  EditorSettings settings;
  MemorySettingsRepository([this.settings = const EditorSettings()]);

  @override
  Future<EditorSettings> load() async => settings;

  @override
  Future<void> save(EditorSettings value) async => settings = value;
}

class MemorySessionRepository implements SessionRepository {
  String? data;
  final List<String?> writes = [];
  final List<String> backups = [];
  bool failPreserve = false;
  bool failWrites = false;
  Completer<void>? firstWrite;
  MemorySessionRepository([this.data]);

  @override
  Future<void> preserve(String value) async {
    if (failPreserve) throw StateError('Backup failed');
    if (!backups.contains(value)) backups.add(value);
  }

  @override
  Future<String?> read() async => data;

  @override
  Future<void> write(String? value) async {
    writes.add(value);
    if (failWrites) throw StateError('Disk full');
    if (writes.length == 1 && firstWrite != null) await firstWrite!.future;
    data = value;
  }
}

class RecordingPrinter implements DocumentPrinter {
  final List<String> printed = [];

  @override
  Future<void> printText(String text) async => printed.add(text);
}

class FakeWindow implements AppWindow {
  void Function()? closeHandler;
  bool destroyed = false;

  @override
  set onCloseRequested(void Function()? handler) => closeHandler = handler;

  @override
  Future<void> destroy() async => destroyed = true;
}
