abstract interface class AppWindow {
  /// Called when the system asks to close the window, which stays open until
  /// [destroy]. Null stops listening.
  set onCloseRequested(void Function()? handler);

  /// Closes the window and ends the application, possibly without returning:
  /// everything must be saved beforehand.
  Future<void> destroy();
}
