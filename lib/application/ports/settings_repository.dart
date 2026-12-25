import 'package:simple_notepad/domain/editor_settings.dart';

abstract interface class SettingsRepository {
  /// Missing or unknown values fall back to their defaults.
  Future<EditorSettings> load();
  Future<void> save(EditorSettings settings);
}
