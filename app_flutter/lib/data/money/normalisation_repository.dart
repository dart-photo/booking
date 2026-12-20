// lib/data/money/normalisation_repository.dart
import 'package:photobooking/data/money/normalisation.dart';

/// Free orders, the data-standardisation checklist and the data staff entered
/// for the caller (be#67). `confirm` and `reject` throw
/// [NormalisationException].
abstract interface class NormalisationRepository {
  /// The caller's status, live (topic `user:<uid>:normalisation`).
  Stream<NormalisationStatus> watchStatus(String uid);

  /// The newest proposals staff entered for the caller (all statuses), live
  /// on the same topic.
  Stream<List<NormalisationProposal>> watchProposals(String uid);

  /// The owner confirms [id]; [idempotencyKey] makes a retry harmless.
  Future<NormalisationProposal> confirm(
    String id, {
    required String idempotencyKey,
  });

  /// The owner rejects [id]; nothing about the account changes.
  Future<NormalisationProposal> reject(String id);
}
