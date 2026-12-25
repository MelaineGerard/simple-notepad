import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:simple_notepad/application/ports/document_picker.dart';

class FilePickerDocumentPicker implements DocumentPicker {
  @override
  Future<String?> pickOpenPath() async => (await FilePicker.pickFile())?.path;

  @override
  Future<String?> pickSavePath(String name) async {
    // file_picker 13 saveFile writes the destination immediately. Selecting a
    // directory instead lets us confirm overwrite and replace files atomically.
    final directory = await FilePicker.pickDirectory(dialogTitle: 'Choose a folder for $name');
    if (directory == null) return null;
    // A directory URI may end with a slash; doubling it would defeat the
    // path comparison that detects already-open files.
    final folder = directory.toFilePath();
    final separator = folder.endsWith(Platform.pathSeparator) ? '' : Platform.pathSeparator;
    return '$folder$separator$name';
  }
}
