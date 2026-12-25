abstract interface class SessionRepository {
  Future<String?> read();

  /// Null clears the session and every backup made by [preserve].
  Future<void> write(String? data);

  /// Backs up data that could not be restored, before it is replaced.
  Future<void> preserve(String data);
}
