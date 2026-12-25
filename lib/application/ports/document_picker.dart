/// Lets the user locate documents. Every method returns null when cancelled.
abstract interface class DocumentPicker {
  Future<String?> pickOpenPath();

  /// Chooses where to save [name], without writing anything.
  Future<String?> pickSavePath(String name);
}
