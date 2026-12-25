import 'package:shared_preferences/shared_preferences.dart';
import 'package:simple_notepad/application/ports/session_repository.dart';

class SharedPreferencesSessionRepository implements SessionRepository {
  static const key = 'editorSessionV1';
  static const backupsKey = 'editorSessionBackupsV1';

  @override
  Future<String?> read() async => (await SharedPreferences.getInstance()).getString(key);

  @override
  Future<void> write(String? data) async {
    final preferences = await SharedPreferences.getInstance();
    final success = data == null ? await preferences.remove(key) :
        await preferences.setString(key, data);
    if (!success) throw StateError('The previous session could not be saved');
    if (data == null && !await preferences.remove(backupsKey)) {
      throw StateError('Recovery backups could not be cleared');
    }
  }

  @override
  Future<void> preserve(String data) async {
    final preferences = await SharedPreferences.getInstance();
    final backups = List<String>.of(preferences.getStringList(backupsKey) ?? []);
    if (backups.contains(data)) return;
    backups.add(data);
    if (!await preferences.setStringList(backupsKey, backups)) {
      throw StateError('The previous recovery data could not be backed up');
    }
  }
}
