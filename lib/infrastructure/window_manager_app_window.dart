import 'dart:io';

import 'package:simple_notepad/application/ports/app_window.dart';
import 'package:window_manager/window_manager.dart';

class WindowManagerAppWindow with WindowListener implements AppWindow {
  final void Function(int code) _exitProcess;
  void Function()? _onCloseRequested;

  WindowManagerAppWindow._(this._exitProcess);

  static Future<WindowManagerAppWindow> initialize({
    void Function(int code) exitProcess = exit,
  }) async {
    await windowManager.ensureInitialized();
    await windowManager.setPreventClose(true);
    final window = WindowManagerAppWindow._(exitProcess);
    windowManager.addListener(window);
    return window;
  }

  @override
  set onCloseRequested(void Function()? handler) => _onCloseRequested = handler;

  @override
  void onWindowClose() => _onCloseRequested?.call();

  /// Ends the process instead of calling `windowManager.destroy()`: while GTK
  /// tears the window down, yaru_window_linux can still query its state, which
  /// randomly crashes the application.
  @override
  Future<void> destroy() async => _exitProcess(0);
}
