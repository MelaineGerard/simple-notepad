import 'package:material_ui/material_ui.dart';
import 'package:simple_notepad/application/settings_service.dart';
import 'package:simple_notepad/domain/editor_settings.dart';
import 'package:simple_notepad/presentation/editor/editor_font_style.dart';
import 'package:simple_notepad/presentation/observable_listenable.dart';

class EditorSettingsDialog extends StatelessWidget {
  final SettingsService settings;

  const EditorSettingsDialog({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ObservableListenable(settings),
      builder: (context, child) => AlertDialog(
        scrollable: true,
        title: const Text('Settings'),
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Dark mode'),
                value: settings.current.darkMode,
                onChanged: (_) => settings.toggleDarkMode(),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<EditorFont>(
                initialValue: settings.current.editorFont,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Editor font'),
                items: EditorFont.values
                    .map((font) => DropdownMenuItem(
                          value: font,
                          child: Text(font.label),
                        ))
                    .toList(),
                onChanged: (font) {
                  if (font != null) settings.changeEditorFont(font);
                },
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Syntax highlighting'),
                subtitle: const Text('Based on the file extension'),
                value: settings.current.syntaxHighlighting,
                onChanged: settings.changeSyntaxHighlighting,
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Restore previous session'),
                subtitle: const Text('Reopen tabs and recover unsaved drafts on startup'),
                value: settings.current.restoreSession,
                onChanged: settings.changeRestoreSession,
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ask to save before quitting'),
                subtitle: Text(settings.current.restoreSession
                    ? 'When off, unsaved drafts are kept for the next session'
                    : 'Always on when the previous session is not restored'),
                // Without session restore, skipping the question would lose drafts.
                value: settings.current.confirmOnQuit || !settings.current.restoreSession,
                onChanged: settings.current.restoreSession ? settings.changeConfirmOnQuit : null,
              ),
              const SizedBox(height: 16),
              Text('Font size: ${settings.current.fontSize.round()}'),
              Slider(
                value: settings.current.fontSize,
                min: 12,
                max: 32,
                divisions: 12,
                label: settings.current.fontSize.round().toString(),
                onChanged: settings.changeFontSize,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
