import 'dart:async';

import 'package:photobooking/data/money/normalisation.dart';
import 'package:photobooking/data/money/normalisation_repository.dart';

/// In-memory `NormalisationRepository`: [set] replaces the status and every
/// watcher sees it. Confirming a proposal marks its item met "via staff", as
/// the server does.
class FakeNormalisationRepository implements NormalisationRepository {
  FakeNormalisationRepository({
    NormalisationStatus? status,
    List<NormalisationProposal> proposals = const [],
  }) : _status = status ?? freeOrders(3),
       _proposals = [...proposals];

  /// A status with [left] of three free orders left and an unmet checklist.
  static NormalisationStatus freeOrders(int left, {int total = 3}) =>
      NormalisationStatus(
        freeOrdersLeft: left,
        freeOrdersTotal: total,
        gateActive: left == 0,
        items: const [
          NormalisationItem(code: NormalisationCodes.phoneVerified, met: false),
        ],
      );

  /// A pending payout-account proposal with a masked preview.
  static NormalisationProposal payoutProposal({
    String id = 'p1',
    NormalisationProposalStatus status = NormalisationProposalStatus.pending,
  }) => NormalisationProposal(
    id: id,
    code: NormalisationCodes.payoutAccount,
    status: status,
    createdAt: DateTime.utc(2026, 12, 18, 8),
    expiresAt: DateTime.utc(2026, 12, 25, 8),
    preview: const {
      'bankCode': 'VCB',
      'accountLast4': '6789',
      'holderName': 'NGUYEN VAN A',
    },
  );

  NormalisationStatus _status;
  final List<NormalisationProposal> _proposals;
  final _changes = StreamController<void>.broadcast();

  /// Every `Idempotency-Key` passed to [confirm], in order.
  final confirmKeys = <String>[];

  void set(NormalisationStatus status) {
    _status = status;
    _changes.add(null);
  }

  void setProposals(List<NormalisationProposal> proposals) {
    _proposals
      ..clear()
      ..addAll(proposals);
    _changes.add(null);
  }

  @override
  Stream<NormalisationStatus> watchStatus(String uid) async* {
    yield _status;
    await for (final _ in _changes.stream) {
      yield _status;
    }
  }

  @override
  Stream<List<NormalisationProposal>> watchProposals(String uid) async* {
    yield List.unmodifiable(_proposals);
    await for (final _ in _changes.stream) {
      yield List.unmodifiable(_proposals);
    }
  }

  NormalisationProposal _answer(String id, NormalisationProposalStatus to) {
    final i = _proposals.indexWhere((p) => p.id == id);
    if (i < 0) {
      throw const NormalisationException(NormalisationError.notFound);
    }
    final p = _proposals[i];
    if (!p.isPending) {
      throw const NormalisationException(NormalisationError.notEligible);
    }
    final answered = NormalisationProposal(
      id: p.id,
      code: p.code,
      status: to,
      createdAt: p.createdAt,
      expiresAt: p.expiresAt,
      decidedAt: DateTime.now().toUtc(),
      preview: p.preview,
    );
    _proposals[i] = answered;
    if (to == NormalisationProposalStatus.confirmed) {
      _status = NormalisationStatus(
        freeOrdersLeft: _status.freeOrdersLeft,
        freeOrdersTotal: _status.freeOrdersTotal,
        gateActive: _status.gateActive,
        standardisedAt: _status.standardisedAt,
        items: [
          for (final item in _status.items)
            item.code == p.code
                ? NormalisationItem(code: item.code, met: true, via: 'staff')
                : item,
        ],
      );
    }
    _changes.add(null);
    return answered;
  }

  @override
  Future<NormalisationProposal> confirm(
    String id, {
    required String idempotencyKey,
  }) async {
    confirmKeys.add(idempotencyKey);
    return _answer(id, NormalisationProposalStatus.confirmed);
  }

  @override
  Future<NormalisationProposal> reject(String id) async =>
      _answer(id, NormalisationProposalStatus.rejected);
}
