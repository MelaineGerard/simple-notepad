import 'dart:typed_data';

abstract interface class DocumentStorage {
  Future<bool> exists(String path);
  Future<Uint8List> read(String path);

  /// Must leave the previous content intact when it fails.
  Future<void> write(String path, Uint8List bytes);
}
