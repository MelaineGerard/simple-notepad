import 'package:material_ui/material_ui.dart';
import 'package:simple_notepad/application/ports/user_prompts.dart';
import 'package:simple_notepad/domain/document.dart';
import 'package:simple_notepad/domain/file_name.dart';

class DialogUserPrompts implements UserPrompts {
  final BuildContext context;
  const DialogUserPrompts(this.context);

  @override
  Future<UnsavedChoice> confirmUnsaved(Document document) async {
    return await showDialog<UnsavedChoice>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('Save changes to “${document.name}”?'),
        content: const Text('Unsaved changes will be lost if you discard them.'),
        actions: [
          TextButton(autofocus: true, onPressed: () => Navigator.pop(context, UnsavedChoice.cancel), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, UnsavedChoice.discard), child: const Text('Discard')),
          FilledButton(onPressed: () => Navigator.pop(context, UnsavedChoice.save), child: const Text('Save')),
        ],
      ),
    ) ?? UnsavedChoice.cancel;
  }

  @override
  Future<String?> requestFileName(String suggestion) {
    var filename = suggestion;
    return showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Save as'),
          content: TextFormField(
            initialValue: filename, autofocus: true,
            decoration: const InputDecoration(
              labelText: 'File name',
              helperText: 'Choose the destination folder next.',
            ),
            onChanged: (value) => setDialogState(() => filename = value),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: isValidFileName(filename) ? () => Navigator.pop(context, filename) : null,
              child: const Text('Choose folder'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Future<bool> confirmOverwrite(String path) async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace existing file?'),
        content: Text(path),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Replace')),
        ],
      ),
    ) ?? false;
  }
}
