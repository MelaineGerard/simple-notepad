import 'dart:async';

/// Change notification without depending on Flutter's ChangeNotifier.
class Observable {
  final List<void Function()> _listeners = [];
  bool _disposed = false;

  void addListener(void Function() listener) {
    if (!_disposed) _listeners.add(listener);
  }

  void removeListener(void Function() listener) => _listeners.remove(listener);

  void notifyListeners() {
    for (final listener in List.of(_listeners)) {
      if (!_listeners.contains(listener)) continue;
      try {
        listener();
      } catch (error, stackTrace) {
        // A faulty observer must not interrupt a save or starve the others.
        Zone.current.handleUncaughtError(error, stackTrace);
      }
    }
  }

  void dispose() {
    _disposed = true;
    _listeners.clear();
  }
}
