import 'dart:async';
import 'dart:convert';

import 'package:simple_notepad/application/document_workspace.dart';
import 'package:simple_notepad/application/ports/session_repository.dart';
import 'package:simple_notepad/application/settings_service.dart';

/// Restores the previous session, then keeps its recovery data up to date.
class SessionRecovery {
  static const _saveDelay = Duration(milliseconds: 300);

  final DocumentWorkspace _workspace;
  final SettingsService _settings;
  final SessionRepository _repository;

  void Function(String message)? _onMessage;
  Timer? _timer;
  Future<void> _writes = Future<void>.value();
  bool _restoring = false;
  bool _stopped = false;
  bool _warningShown = false;

  /// Set when the original data could not be backed up: replacing it would
  /// destroy the only copy of the user's drafts.
  bool _paused = false;

  /// Holds back scheduled saves while the application is asking to quit.
  bool suspended = false;

  SessionRecovery({
    required this._workspace,
    required this._settings,
    required this._repository,
  });

  bool get _enabled => _settings.current.restoreSession;

  /// Whether quitting may skip the unsaved-changes question: the user opted
  /// out of it and the drafts will really be there on the next start.
  bool get keepsDraftsOnQuit =>
      !_settings.current.confirmOnQuit && _enabled && !_paused;

  /// Completes once the workspace is ready for editing. Never throws:
  /// problems are reported through [onMessage].
  Future<void> start({required void Function(String message) onMessage}) async {
    _onMessage = onMessage;
    _restoring = true;
    _workspace.addListener(_schedule);
    _settings.addListener(_schedule);
    await _restore();
    _restoring = false;
    _schedule();
  }

  void stop() {
    _stopped = true;
    _timer?.cancel();
    _workspace.removeListener(_schedule);
    _settings.removeListener(_schedule);
  }

  /// Writes the final session, leaving out the drafts discarded by the user.
  Future<void> flushForQuit() {
    _timer?.cancel();
    return _queue(quitting: true);
  }

  Future<void> _restore() async {
    String? originalData;
    try {
      await _settings.ready;
      if (_stopped) return;
      if (!_enabled) {
        await _repository.write(null);
        return;
      }
      final data = await _repository.read();
      originalData = data;
      if (_stopped || data == null) return;
      final decoded = jsonDecode(data);
      if (decoded is! Map<String, dynamic> || decoded['version'] != 1 || decoded['documents'] is! List) {
        throw const FormatException('Invalid saved session');
      }
      final warnings = await _workspace.restoreSession(decoded);
      if (warnings.isEmpty) return;
      await _preserve(data);
      _report(warnings.join('\n') + (_paused
          ? '\nRecovery saving is paused because the original session could not be backed up.' : ''));
    } catch (_) {
      if (originalData != null) { await _preserve(originalData); }
      else { _paused = true; }
      _report(_paused
          ? 'Recovery saving is paused because the previous session could not be backed up. Open documents are unchanged.'
          : 'The previous session could not be restored. Its recovery data was backed up; a new document is ready.');
    }
  }

  Future<void> _preserve(String data) async {
    try { await _repository.preserve(data); }
    catch (_) { _paused = true; }
  }

  Future<void> _queue({bool quitting = false}) {
    if (_paused && _enabled) return Future<void>.value();
    final data = _enabled ? jsonEncode(_workspace.exportSession(quitting: quitting)) : null;
    final write = _writes.catchError((Object _) {}).then((_) async {
      await _repository.write(data);
      if (data == null) _paused = false;
    });
    _writes = write;
    return write;
  }

  void _schedule() {
    if (_stopped || _restoring || suspended || _paused && _enabled) return;
    _timer?.cancel();
    _timer = Timer(_saveDelay, () {
      unawaited(_queue().then((_) {
        _warningShown = false;
      }).catchError((Object _) {
        if (_warningShown) return;
        _warningShown = true;
        _report('Session recovery could not be saved. Your open documents are unchanged.');
      }));
    });
  }

  void _report(String message) {
    if (!_stopped) _onMessage?.call(message);
  }
}
