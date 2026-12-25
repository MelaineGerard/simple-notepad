import 'package:flutter/foundation.dart';
import 'package:simple_notepad/domain/observable.dart';

/// Lets Flutter widgets such as ListenableBuilder follow an [Observable].
class ObservableListenable implements Listenable {
  final Observable _source;
  const ObservableListenable(this._source);

  @override
  void addListener(VoidCallback listener) => _source.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => _source.removeListener(listener);

  @override
  bool operator ==(Object other) =>
      other is ObservableListenable && identical(other._source, _source);

  @override
  int get hashCode => identityHashCode(_source);
}
