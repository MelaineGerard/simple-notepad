import 'dart:io';
import 'dart:typed_data';

import 'package:simple_notepad/application/ports/document_storage.dart';

class LocalDocumentStorage implements DocumentStorage {
  final Future<void> Function(File file, Uint8List bytes)? writeTemporary;
  LocalDocumentStorage({this.writeTemporary});

  @override
  Future<bool> exists(String path) => File(path).exists();

  @override
  Future<Uint8List> read(String path) => File(path).readAsBytes();

  @override
  Future<void> write(String path, Uint8List bytes) async {
    final original = File(path);
    final target = File(await original.exists()
        ? await original.resolveSymbolicLinks() : original.absolute.path);
    final stat = await target.stat();
    final temporary = await target.parent.createTemp('.simple-notepad-');
    try {
      final staged = File('${temporary.path}${Platform.pathSeparator}document');
      if (writeTemporary != null) { await writeTemporary!(staged, bytes); }
      else { await staged.writeAsBytes(bytes, flush: true); }
      if (stat.type == FileSystemEntityType.file && Platform.isLinux) {
        final result = await Process.run('chmod', [
          (stat.mode & 0x1ff).toRadixString(8), staged.path,
        ]);
        if (result.exitCode != 0) throw FileSystemException('Could not preserve file permissions', path);
      }
      await staged.rename(target.path);
    } finally {
      await temporary.delete(recursive: true);
    }
  }
}
