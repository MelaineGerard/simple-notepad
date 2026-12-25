import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simple_notepad/infrastructure/file_picker_document_picker.dart';

class DirectoryPicker extends FilePickerPlatform {
  final String? directory;
  DirectoryPicker(this.directory);

  @override
  Future<String?> getDirectoryPath({
    String? dialogTitle,
    String? initialDirectory,
    AndroidOptions androidOptions = const AndroidOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => directory;
}

void main() {
  test('save path joins the picked folder and name with a single separator', () async {
    final original = FilePickerPlatform.instance;
    addTearDown(() => FilePickerPlatform.instance = original);
    final picker = FilePickerDocumentPicker();
    Future<String?> pick(String? directory) {
      FilePickerPlatform.instance = DirectoryPicker(directory);
      return picker.pickSavePath('note.txt');
    }
    expect(await pick('/home/me/Mes notes é'), '/home/me/Mes notes é/note.txt');
    expect(await pick('/home/me/'), '/home/me/note.txt');
    expect(await pick('/'), '/note.txt');
    expect(await pick(null), isNull);
  });
}
