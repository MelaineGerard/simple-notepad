import 'package:simple_notepad/domain/document.dart';

enum UnsavedChoice { save, discard, cancel }

/// Questions the use cases need answered before they can continue.
abstract interface class UserPrompts {
  Future<UnsavedChoice> confirmUnsaved(Document document);

  /// Returns null when cancelled.
  Future<String?> requestFileName(String suggestion);
  Future<bool> confirmOverwrite(String path);
}
