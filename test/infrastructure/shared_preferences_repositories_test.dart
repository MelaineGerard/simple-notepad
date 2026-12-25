import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simple_notepad/application/settings_service.dart';
import 'package:simple_notepad/domain/editor_settings.dart';
import 'package:simple_notepad/infrastructure/shared_preferences_session_repository.dart';
import 'package:simple_notepad/infrastructure/shared_preferences_settings_repository.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<SettingsService> openSettings() async {
    final settings = SettingsService(SharedPreferencesSettingsRepository());
    await settings.ready;
    return settings;
  }

  test('font preference survives a new settings instance', () async {
    await (await openSettings()).changeEditorFont(EditorFont.monospace);
    expect((await openSettings()).current.editorFont, EditorFont.monospace);
  });

  test('syntax preference persists across application settings instances', () async {
    await (await openSettings()).changeSyntaxHighlighting(false);
    expect((await openSettings()).current.syntaxHighlighting, isFalse);
  });

  test('restore preference persists', () async {
    await (await openSettings()).changeRestoreSession(false);
    expect((await openSettings()).current.restoreSession, isFalse);
  });

  test('quit confirmation is on by default and its opt-out persists', () async {
    expect((await openSettings()).current.confirmOnQuit, isTrue);
    await (await openSettings()).changeConfirmOnQuit(false);
    expect((await openSettings()).current.confirmOnQuit, isFalse);
  });

  test('unknown saved font falls back without resetting existing settings', () async {
    SharedPreferences.setMockInitialValues({
      'editorFont': 'removed-font',
      'darkMode': true,
      'fontSize': 20.0,
    });
    final settings = (await openSettings()).current;
    expect(settings.editorFont, EditorFont.system);
    expect(settings.darkMode, isTrue);
    expect(settings.fontSize, 20);
  });

  test('settings keep the keys and values written by earlier releases', () async {
    await SharedPreferencesSettingsRepository().save(const EditorSettings(
      darkMode: true, fontSize: 18, editorFont: EditorFont.monospace,
      syntaxHighlighting: false, restoreSession: false,
    ));
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('darkMode'), isTrue);
    expect(preferences.getDouble('fontSize'), 18);
    expect(preferences.getString('editorFont'), 'monospace');
    expect(preferences.getBool('syntaxHighlighting'), isFalse);
    expect(preferences.getBool('restoreSession'), isFalse);
  });

  test('local recovery backup is deduplicated and cleared only by explicit opt-out', () async {
    final recovery = SharedPreferencesSessionRepository();
    await recovery.preserve('original draft');
    await recovery.preserve('original draft');
    final preferences = await SharedPreferences.getInstance();
    const backupsKey = SharedPreferencesSessionRepository.backupsKey;
    expect(preferences.getStringList(backupsKey), ['original draft']);
    await recovery.write(null);
    expect(preferences.getStringList(backupsKey), isNull);
  });
}
