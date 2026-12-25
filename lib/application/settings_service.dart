import 'package:simple_notepad/application/ports/settings_repository.dart';
import 'package:simple_notepad/domain/editor_settings.dart';
import 'package:simple_notepad/domain/observable.dart';

class SettingsService extends Observable {
  final SettingsRepository _repository;
  EditorSettings _current = const EditorSettings();
  late final Future<void> ready = _load();

  SettingsService(this._repository) {
    ready.ignore();
  }

  EditorSettings get current => _current;

  Future<void> _load() async {
    _current = await _repository.load();
    notifyListeners();
  }

  Future<void> _change(EditorSettings Function(EditorSettings) change) async {
    // Changing a setting before the saved ones are known would erase them.
    await ready;
    _current = change(_current);
    notifyListeners();
    await _repository.save(_current);
  }

  Future<void> toggleDarkMode() =>
      _change((settings) => settings.copyWith(darkMode: !settings.darkMode));

  Future<void> changeFontSize(double value) =>
      _change((settings) => settings.copyWith(fontSize: value));

  Future<void> changeEditorFont(EditorFont font) =>
      _change((settings) => settings.copyWith(editorFont: font));

  Future<void> changeSyntaxHighlighting(bool enabled) =>
      _change((settings) => settings.copyWith(syntaxHighlighting: enabled));

  Future<void> changeRestoreSession(bool enabled) =>
      _change((settings) => settings.copyWith(restoreSession: enabled));

  Future<void> changeConfirmOnQuit(bool enabled) =>
      _change((settings) => settings.copyWith(confirmOnQuit: enabled));
}
