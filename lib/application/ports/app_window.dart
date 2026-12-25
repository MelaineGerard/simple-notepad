abstract interface class AppWindow {
  /// Called when the system asks to close the window, which stays open until
  /// [destroy]. Null stops listening.
  set onCloseRequested(void Function()? handler);
  Future<void> destroy();
}
