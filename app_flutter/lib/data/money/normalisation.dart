// lib/data/money/normalisation.dart
import 'package:flutter/foundation.dart';

/// One requirement of the data checklist (`GET /v1/me/normalisation`).
@immutable
class NormalisationItem {
  const NormalisationItem({required this.code, required this.met, this.via});

  final String code;
  final bool met;

  /// `self` or `staff` once met, else null.
  final String? via;

  @override
  bool operator ==(Object other) =>
      other is NormalisationItem &&
      other.code == code &&
      other.met == met &&
      other.via == via;

  @override
  int get hashCode => Object.hash(code, met, via);
}

/// The caller's free orders and data-standardisation checklist (be#67).
@immutable
class NormalisationStatus {
  const NormalisationStatus({
    required this.freeOrdersLeft,
    required this.freeOrdersTotal,
    required this.gateActive,
    required this.items,
    this.standardisedAt,
  });

  final int freeOrdersLeft;
  final int freeOrdersTotal;

  /// True once the free orders are used up and the data is not standardised:
  /// a new order is refused with `normalisation_required`.
  final bool gateActive;
  final List<NormalisationItem> items;
  final DateTime? standardisedAt;

  /// Reads the `MyNormalisation` schema; a wrong shape throws
  /// [FormatException].
  static NormalisationStatus fromJson(Object? json) {
    if (json is! Map) {
      throw const FormatException('normalisation must be an object');
    }
    int count(String k) {
      final v = json[k];
      if (v is int) return v;
      throw FormatException('normalisation.$k must be an integer');
    }

    final items = json['items'];
    final at = json['standardisedAt'];
    return NormalisationStatus(
      freeOrdersLeft: count('freeOrdersLeft'),
      freeOrdersTotal: count('freeOrdersTotal'),
      gateActive: json['gateActive'] == true,
      items: List.unmodifiable([
        if (items is List)
          for (final i in items)
            if (i is Map && i['code'] is String)
              NormalisationItem(
                code: i['code'] as String,
                met: i['met'] == true,
                via: i['via'] is String ? i['via'] as String : null,
              ),
      ]),
      standardisedAt: at is String ? DateTime.tryParse(at)?.toUtc() : null,
    );
  }
}

/// The requirement codes the checklist knows today (`phone_verified` is the
/// caller's own, `payout_account` can also be entered by staff).
abstract final class NormalisationCodes {
  static const phoneVerified = 'phone_verified';
  static const payoutAccount = 'payout_account';
}

enum NormalisationProposalStatus {
  pending,
  confirmed,
  rejected,
  expired;

  static NormalisationProposalStatus? fromCode(Object? c) {
    for (final s in values) {
      if (s.name == c) return s;
    }
    return null;
  }
}

/// Data staff entered for the caller (`NormalisationProposal`). [preview] is
/// the masked view the server returns (keys such as `bankCode`,
/// `accountLast4`, `holderName`); the full value never reaches the app.
@immutable
class NormalisationProposal {
  const NormalisationProposal({
    required this.id,
    required this.code,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
    this.decidedAt,
    this.preview = const {},
  });

  final String id;
  final String code;
  final NormalisationProposalStatus status;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? decidedAt;
  final Map<String, String> preview;

  bool get isPending => status == NormalisationProposalStatus.pending;

  /// Reads one `NormalisationProposal`; a wrong shape throws
  /// [FormatException].
  static NormalisationProposal fromJson(Object? json) {
    if (json is! Map) {
      throw const FormatException('proposal must be an object');
    }
    String text(String k) {
      final v = json[k];
      if (v is String && v.isNotEmpty) return v;
      throw FormatException('proposal.$k must be a string');
    }

    DateTime instant(String k) =>
        DateTime.tryParse(text(k))?.toUtc() ??
        (throw FormatException('proposal.$k must be a date-time'));

    final status = NormalisationProposalStatus.fromCode(json['status']);
    if (status == null) {
      throw const FormatException('proposal.status is unknown');
    }
    final decided = json['decidedAt'];
    final preview = json['preview'];
    return NormalisationProposal(
      id: text('id'),
      code: text('code'),
      status: status,
      createdAt: instant('createdAt'),
      expiresAt: instant('expiresAt'),
      decidedAt: decided is String ? DateTime.tryParse(decided)?.toUtc() : null,
      preview: {
        if (preview is Map)
          for (final e in preview.entries)
            if (e.key is String && e.value is String)
              e.key as String: e.value as String,
      },
    );
  }
}

/// Why confirming or rejecting a proposal failed.
enum NormalisationError {
  /// No longer pending (answered or expired): `not_eligible`.
  notEligible,

  /// Not the caller's or unknown: `not_found`.
  notFound,

  /// A payout is in flight on the account being replaced: `conflict`.
  conflict,
  network,
  unknown,
}

class NormalisationException implements Exception {
  const NormalisationException(this.error);
  final NormalisationError error;

  @override
  String toString() => 'NormalisationException($error)';
}
