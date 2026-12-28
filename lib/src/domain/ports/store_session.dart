/// Handle representing an active remote store edit or transaction session.
abstract interface class StoreSession {
  /// Unique identifier of the remote edit session.
  String get id;

  /// Target package name / application ID bound to this session.
  String get packageName;
}

/// Port managing the lifecycle of atomic store edit sessions.
abstract interface class StoreSessionManager {
  /// Opens a new edit session for [packageName].
  Future<StoreSession> createSession(String packageName);

  /// Commits all changes staged in [session].
  Future<void> commitSession(StoreSession session, {bool changesNotSentForReview = false});

  /// Discards [session] without publishing staged changes.
  Future<void> deleteSession(StoreSession session);
}
