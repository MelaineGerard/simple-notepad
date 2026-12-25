import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simple_notepad/infrastructure/window_manager_app_window.dart';
import 'package:window_manager/window_manager.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('window_manager');
  late List<String> calls;
  late List<int> exitCodes;
  late WindowManagerAppWindow window;

  setUp(() async {
    calls = [];
    exitCodes = [];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return true;
    });
    window = await WindowManagerAppWindow.initialize(exitProcess: exitCodes.add);
  });

  tearDown(() {
    windowManager.removeListener(window);
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test('a native close request is forwarded without ending the application', () {
    var requests = 0;
    window.onCloseRequested = () => requests++;
    window.onWindowClose();
    expect(calls, contains('setPreventClose'));
    expect(requests, 1);
    expect(exitCodes, isEmpty);
  });

  test('destroying the window ends the process without a native teardown', () async {
    calls.clear();
    await window.destroy();
    expect(exitCodes, [0]);
    expect(calls, isEmpty);
  });
}
