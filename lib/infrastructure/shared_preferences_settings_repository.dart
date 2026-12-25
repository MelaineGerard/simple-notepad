import 'package:shared_preferences/shared_preferences.dart';
import 'package:simple_notepad/application/ports/settings_repository.dart';
import 'package:simple_notepad/domain/editor_settings.dart';

class SharedPreferencesSettingsRepository implements SettingsRepository {
  @override
  Future<EditorSettings> load() async {
    final preferences = await SharedPreferences.getInstance();
    return const EditorSettings().copyWith(
      darkMode: preferences.getBool('darkMode'),
      fontSize: preferences.getDouble('fontSize'),
      editorFont: EditorFont.values.asNameMap()[preferences.getString('editorFont')],
      syntaxHighlighting: preferences.getBool('syntaxHighlighting'),
      restoreSession: preferences.getBool('restoreSession'),
      confirmOnQuit: preferences.getBool('confirmOnQuit'),
    );
  }

  @override
  Future<void> save(EditorSettings settings) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('darkMode', settings.darkMode);
    await preferences.setDouble('fontSize', settings.fontSize);
    await preferences.setString('editorFont', settings.editorFont.name);
    await preferences.setBool('syntaxHighlighting', settings.syntaxHighlighting);
    await preferences.setBool('restoreSession', settings.restoreSession);
    await preferences.setBool('confirmOnQuit', settings.confirmOnQuit);
  }
}
