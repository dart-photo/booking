// lib/data/spot_walks/consent_repository.dart

/// What the server keeps of the user's answers to collecting walks. Refusals
/// are `ApiException`s.
abstract interface class ConsentRepository {
  /// Records one decision: the text the user saw ([version]) and when they
  /// chose. The same decision again stores nothing, so it is safe to repeat.
  /// A withdrawal also deletes the raw tracks of the walks already decided.
  Future<void> put({
    required bool granted,
    required String version,
    required DateTime decidedAt,
  });
}
