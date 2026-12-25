import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:simple_notepad/domain/observable.dart';

void main() {
  test('a failing listener is reported without interrupting the others', () {
    final errors = <Object>[];
    var notified = 0;
    runZonedGuarded(() {
      final observable = Observable()
        ..addListener(() => throw StateError('broken observer'))
        ..addListener(() => notified++);
      observable.notifyListeners();
    }, (error, _) => errors.add(error));
    expect(notified, 1);
    expect(errors.single, isA<StateError>());
  });

  test('listeners removed during a notification are not called', () {
    final observable = Observable();
    var notified = 0;
    void second() => notified++;
    observable
      ..addListener(() => observable.removeListener(second))
      ..addListener(second);
    observable.notifyListeners();
    expect(notified, 0);
  });
}
