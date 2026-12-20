// lib/data/money/normalisation_repository.dart
import 'package:photobooking/data/money/normalisation.dart';

/// Free orders and the data-standardisation checklist (be#67). Proposals and
/// confirm/reject arrive with the checklist screen (P11).
abstract interface class NormalisationRepository {
  /// The caller's status, live (topic `user:<uid>:normalisation`).
  Stream<NormalisationStatus> watchStatus(String uid);
}
