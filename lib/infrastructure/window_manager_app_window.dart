import 'package:simple_notepad/application/ports/app_window.dart';
import 'package:window_manager/window_manager.dart';

class WindowManagerAppWindow with WindowListener implements AppWindow {
  void Function()? _onCloseRequested;

  WindowManagerAppWindow._();

  static Future<WindowManagerAppWindow> initialize() async {
    await windowManager.ensureInitialized();
    await windowManager.setPreventClose(true);
    final window = WindowManagerAppWindow._();
    windowManager.addListener(window);
    return window;
  }

  @override
  set onCloseRequested(void Function()? handler) => _onCloseRequested = handler;

  @override
  void onWindowClose() => _onCloseRequested?.call();

  @override
  Future<void> destroy() => windowManager.destroy();
}
