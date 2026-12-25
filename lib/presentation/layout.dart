import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:simple_notepad/application/document_workspace.dart';
import 'package:simple_notepad/application/ports/app_window.dart';
import 'package:simple_notepad/application/ports/document_printer.dart';
import 'package:simple_notepad/application/session_recovery.dart';
import 'package:simple_notepad/application/settings_service.dart';
import 'package:simple_notepad/domain/document.dart';
import 'package:simple_notepad/domain/text_encoding.dart';
import 'package:simple_notepad/presentation/dialog_user_prompts.dart';
import 'package:simple_notepad/presentation/editor/document_editor.dart';
import 'package:simple_notepad/presentation/pages/home.dart';
import 'package:simple_notepad/presentation/partials/appbar_actions.dart';
import 'package:simple_notepad/presentation/partials/editor_settings_dialog.dart';
import 'package:simple_notepad/presentation/partials/editor_status_bar.dart';
import 'package:simple_notepad/presentation/partials/find_replace_bar.dart';
import 'package:yaru/widgets.dart';

class AppLayout extends StatefulWidget {
  final DocumentWorkspace workspace;
  final SettingsService settings;
  final DocumentPrinter printer;
  final AppWindow window;

  /// Null disables session recovery altogether.
  final SessionRecovery? recovery;

  const AppLayout({super.key, required this.workspace, required this.settings,
    required this.printer, required this.window, this.recovery});

  @override
  State<AppLayout> createState() => _AppLayoutState();
}

class _AppLayoutState extends State<AppLayout> {
  late final DocumentWorkspace workspace = widget.workspace;
  final Map<Document, DocumentEditor> _editors = {};
  final _findController = TextEditingController();
  final _replaceController = TextEditingController();
  final _findFocus = FocusNode();
  bool _showFind = false;
  bool _showReplace = false;
  bool _matchCase = false;
  bool _restoring = false;
  bool _focusMode = false;
  bool _busy = false;
  bool _closing = false;

  DocumentEditor get _activeEditor => _editorOf(workspace.active);

  DocumentEditor _editorOf(Document document) => _editors.putIfAbsent(
      document, () => DocumentEditor(document, widget.settings));

  @override
  void initState() {
    super.initState();
    workspace.addListener(_changed);
    widget.window.onCloseRequested = () => _command('Quit');
    if (widget.recovery != null) {
      _restoring = true;
      _busy = true;
      _restoreSession(widget.recovery!);
    }
  }

  void _changed() {
    if (!mounted) return;
    _releaseClosedEditors();
    setState(() {});
  }

  void _releaseClosedEditors() {
    final open = workspace.documents.toSet();
    final closed = [
      for (final document in _editors.keys) if (!open.contains(document)) document,
    ].map((document) => _editors.remove(document)!).toList();
    if (closed.isEmpty) return;
    // Their widgets stay mounted until the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final editor in closed) { editor.dispose(); }
    });
  }

  void _showMessage(String message) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _restoreSession(SessionRecovery recovery) async {
    await recovery.start(onMessage: _showMessage);
    if (!mounted) return;
    setState(() { _restoring = false; _busy = false; });
    _focusEditor();
  }

  void _setClosing(bool closing) {
    widget.recovery?.suspended = closing;
    if (mounted) setState(() => _closing = closing);
  }

  void _focusEditor() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_closing && !_restoring) _activeEditor.focusNode.requestFocus();
    });
  }

  void _toggleFocusMode() {
    if (_closing || _restoring) return;
    if (!_focusMode) _closeFind();
    setState(() => _focusMode = !_focusMode);
    _focusEditor();
  }

  void _syncSearch() {
    _activeEditor.textController.search(
      _showFind ? _findController.text : '', caseSensitive: _matchCase,
    );
  }

  void _openFind(bool replace) {
    if (_closing) return;
    setState(() { _showFind = true; _showReplace = replace; _focusMode = false; });
    _syncSearch();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _findFocus.requestFocus();
    });
  }

  void _closeFind() {
    setState(() => _showFind = false);
    for (final editor in _editors.values) { editor.textController.search(''); }
    _focusEditor();
  }

  void _escape() {
    if (_showFind) { _closeFind(); }
    else if (_focusMode) { _toggleFocusMode(); }
  }

  Future<void> _run(Future<void> Function() operation) async {
    if (_busy) return;
    _busy = true;
    try {
      await operation();
    } catch (error) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Could not complete the action'),
            content: Text('$error\n\nYour open documents have been kept. For a different file encoding, use Open with encoding or the encoding selector.'),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
          ),
        );
      }
    } finally {
      _busy = false;
      if (mounted) _syncSearch();
      _focusEditor();
    }
  }

  Future<TextEncoding?> _chooseEncoding() {
    var selected = TextEncoding.utf8;
    return showDialog<TextEncoding>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Open with encoding'),
          content: DropdownButtonFormField<TextEncoding>(
            initialValue: selected,
            decoration: const InputDecoration(labelText: 'File encoding'),
            items: TextEncoding.values.map((encoding) => DropdownMenuItem(value: encoding, child: Text(encoding.label))).toList(),
            onChanged: (encoding) => setDialogState(() => selected = encoding!),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, selected), child: const Text('Open')),
          ],
        ),
      ),
    );
  }

  void _showSettings() {
    showDialog<void>(
      context: context,
      builder: (_) => EditorSettingsDialog(settings: widget.settings),
    );
  }

  void _showAbout() {
    showAboutDialog(
      context: context,
      applicationName: 'Simple Notepad',
      applicationVersion: '0.3.1',
      applicationLegalese: '© 2026 - Melaine Gérard',
      applicationIcon: const Icon(Icons.note),
    );
  }

  void _command(String command) {
    if (_closing) return;
    if (command == 'Find') { _openFind(false); return; }
    if (command == 'Find & Replace') { _openFind(true); return; }
    if (command == 'Settings') { _showSettings(); return; }
    if (command == 'About') { _showAbout(); return; }
    if (command == 'Focus mode') { _toggleFocusMode(); return; }
    if (command == 'Undo') { _activeEditor.undoController.undo(); _focusEditor(); return; }
    if (command == 'Redo') { _activeEditor.undoController.redo(); _focusEditor(); return; }
    _run(() async {
      final document = workspace.active;
      final prompts = DialogUserPrompts(context);
      switch (command) {
        case 'New':
          workspace.newDocument();
          break;
        case 'Open':
          await workspace.open();
          break;
        case 'Open with encoding':
          final encoding = await _chooseEncoding();
          if (encoding != null) await workspace.open(encoding: encoding);
          break;
        case 'Save':
          await workspace.save(document, prompts);
          break;
        case 'Save as':
          await workspace.save(document, prompts, saveAs: true);
          break;
        case 'Print':
          await widget.printer.printText(document.text);
          break;
        case 'Close tab':
          await workspace.close(document, prompts);
          break;
        case 'Quit':
          _setClosing(true);
          _activeEditor.focusNode.unfocus();
          try {
            final keepDrafts = widget.recovery?.keepsDraftsOnQuit ?? false;
            if (await workspace.canQuit(prompts, keepDrafts: keepDrafts)) {
              await widget.recovery?.flushForQuit();
              await widget.window.destroy();
            }
          } finally {
            _setClosing(false);
          }
          break;
      }
    });
  }

  @override
  void dispose() {
    widget.recovery?.stop();
    widget.window.onCloseRequested = null;
    workspace.removeListener(_changed);
    for (final editor in _editors.values) { editor.dispose(); }
    _findController.dispose();
    _replaceController.dispose();
    _findFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = workspace.active;
    final activeEditor = _activeEditor;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f11): _toggleFocusMode,
        const SingleActivator(LogicalKeyboardKey.keyF, control: true, shift: true): _toggleFocusMode,
        if (_focusMode || _showFind) const SingleActivator(LogicalKeyboardKey.escape): _escape,
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): () => _command('Find'),
        const SingleActivator(LogicalKeyboardKey.keyH, control: true): () => _command('Find & Replace'),
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): () => _command('New'),
        const SingleActivator(LogicalKeyboardKey.keyT, control: true): () => _command('New'),
        const SingleActivator(LogicalKeyboardKey.keyW, control: true): () => _command('Close tab'),
        const SingleActivator(LogicalKeyboardKey.keyQ, control: true): () => _command('Quit'),
        const SingleActivator(LogicalKeyboardKey.keyO, control: true): () => _command('Open'),
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): () => _command('Save'),
        const SingleActivator(LogicalKeyboardKey.keyS, control: true, shift: true): () => _command('Save as'),
        const SingleActivator(LogicalKeyboardKey.keyP, control: true): () => _command('Print'),
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true): () => _command('Undo'),
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true, shift: true): () => _command('Redo'),
        const SingleActivator(LogicalKeyboardKey.keyY, control: true): () => _command('Redo'),
      },
      child: AbsorbPointer(
        absorbing: _closing || _restoring,
        child: Scaffold(
        appBar: _focusMode ? null : YaruWindowTitleBar(
          title: Text('${active.isDirty ? '• ' : ''}${active.name} — Simple Notepad'),
          onClose: (_) => _command('Quit'),
          actions: [
            AppBarActions(undoController: activeEditor.undoController, onCommand: _command),
          ],
        ),
        bottomNavigationBar: _focusMode ? null : EditorStatusBar(
          textController: activeEditor.textController,
          trailing: Tooltip(
            message: 'Encoding for saving',
            child: DropdownButton<TextEncoding>(
              value: active.encoding,
              isDense: true,
              underline: const SizedBox.shrink(),
              items: TextEncoding.values.map((encoding) => DropdownMenuItem(value: encoding, child: Text(encoding.label))).toList(),
              onChanged: (encoding) { if (encoding != null) active.encoding = encoding; },
            ),
          ),
        ),
        body: Column(children: [
          if (_restoring) const LinearProgressIndicator(semanticsLabel: 'Restoring previous session'),
          if (_focusMode)
            Align(alignment: Alignment.centerRight, child: IconButton(
              tooltip: 'Exit focus mode (Esc)', onPressed: _toggleFocusMode,
              icon: const Icon(Icons.fullscreen_exit),
            )),
          if (!_focusMode)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (var i = 0; i < workspace.documents.length; i++)
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: InputChip(
                      key: ValueKey('tab-${workspace.documents[i].id}'),
                      label: Text('${workspace.documents[i].isDirty ? '• ' : ''}${workspace.documents[i].name}'),
                      tooltip: workspace.documents[i].path ?? 'Unsaved document',
                      selected: i == workspace.activeIndex,
                      onPressed: () { workspace.select(i); _syncSearch(); _focusEditor(); },
                      onDeleted: () {
                        final document = workspace.documents[i];
                        _run(() async { await workspace.close(document, DialogUserPrompts(context)); });
                      },
                      deleteButtonTooltipMessage: 'Close ${workspace.documents[i].name}',
                    ),
                  ),
                IconButton(tooltip: 'New tab (Ctrl+T)', onPressed: () => _command('New'), icon: const Icon(Icons.add)),
              ]),
            ),
          if (_showFind)
            FindReplaceBar(
              document: activeEditor.textController,
              findController: _findController, replaceController: _replaceController,
              findFocus: _findFocus, showReplace: _showReplace, caseSensitive: _matchCase,
              onQueryChanged: (_) => _syncSearch(),
              onCaseChanged: (value) { setState(() => _matchCase = value); _syncSearch(); },
              onClose: _closeFind,
            ),
          Expanded(
            key: const ValueKey('editor'),
            child: LayoutBuilder(builder: (context, constraints) => IndexedStack(
              index: workspace.activeIndex,
              children: [
                for (final document in workspace.documents)
                  HomePage(
                    key: ValueKey(document.id),
                    settings: widget.settings,
                    constraints: constraints,
                    textController: _editorOf(document).textController,
                    undoController: _editorOf(document).undoController,
                    focusNode: _editorOf(document).focusNode,
                    autofocus: document == active && !_restoring,
                    readOnly: _restoring || _closing,
                  ),
              ],
            )),
          ),
        ]),
        ),
      ),
    );
  }
}
