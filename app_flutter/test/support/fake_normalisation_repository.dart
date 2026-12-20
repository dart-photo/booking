import 'dart:async';

import 'package:photobooking/data/money/normalisation.dart';
import 'package:photobooking/data/money/normalisation_repository.dart';

/// In-memory `NormalisationRepository`: [set] replaces the status and every
/// watcher sees it.
class FakeNormalisationRepository implements NormalisationRepository {
  FakeNormalisationRepository({NormalisationStatus? status})
    : _status = status ?? freeOrders(3);

  /// A status with [left] of three free orders left and an unmet checklist.
  static NormalisationStatus freeOrders(int left, {int total = 3}) =>
      NormalisationStatus(
        freeOrdersLeft: left,
        freeOrdersTotal: total,
        gateActive: left == 0,
        items: const [NormalisationItem(code: 'phone', met: false)],
      );

  NormalisationStatus _status;
  final _changes = StreamController<NormalisationStatus>.broadcast();

  void set(NormalisationStatus status) {
    _status = status;
    _changes.add(status);
  }

  @override
  Stream<NormalisationStatus> watchStatus(String uid) async* {
    yield _status;
    yield* _changes.stream;
  }
}
