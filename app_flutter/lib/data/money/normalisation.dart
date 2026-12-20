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
