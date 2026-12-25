import 'package:material_ui/material_ui.dart';
import 'package:simple_notepad/application/document_workspace.dart';
import 'package:simple_notepad/application/session_recovery.dart';
import 'package:simple_notepad/application/settings_service.dart';
import 'package:simple_notepad/infrastructure/file_picker_document_picker.dart';
import 'package:simple_notepad/infrastructure/local_document_storage.dart';
import 'package:simple_notepad/infrastructure/pdf_document_printer.dart';
import 'package:simple_notepad/infrastructure/shared_preferences_session_repository.dart';
import 'package:simple_notepad/infrastructure/shared_preferences_settings_repository.dart';
import 'package:simple_notepad/infrastructure/window_manager_app_window.dart';
import 'package:simple_notepad/presentation/application.dart';
import 'package:simple_notepad/presentation/layout.dart';
import 'package:yaru/widgets.dart';

/// Composition root: the only place where ports meet their adapters.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await YaruWindowTitleBar.ensureInitialized();
  final window = await WindowManagerAppWindow.initialize();
  final settings = SettingsService(SharedPreferencesSettingsRepository());
  final workspace = DocumentWorkspace(
    storage: LocalDocumentStorage(),
    picker: FilePickerDocumentPicker(),
  );
  runApp(SimpleNotepadApplication(
    settings: settings,
    home: AppLayout(
      workspace: workspace,
      settings: settings,
      printer: PdfDocumentPrinter(),
      window: window,
      recovery: SessionRecovery(
        workspace: workspace,
        settings: settings,
        repository: SharedPreferencesSessionRepository(),
      ),
    ),
  ));
}
