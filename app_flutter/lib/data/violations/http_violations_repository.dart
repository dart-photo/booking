import 'dart:async';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/violations/violation.dart';
import 'package:photobooking/data/violations/violations_repository.dart';

/// `ViolationsRepository` over `GET /v1/me/violations` and
/// `POST /v1/me/violations/{id}/appeal` (be#84).
class HttpViolationsRepository implements ViolationsRepository {
  HttpViolationsRepository({
    required this.api,
    required this._currentUid,
    this.channel,
  });

  final ApiClient api;
  final RealtimeChannel? channel;
  final String Function() _currentUid;

  @override
  Stream<MyViolations> watch() {
    final uid = _currentUid();
    if (uid.isEmpty) return Stream.value(const MyViolations());
    return watchQuery<MyViolations>(
      topics: ['user:$uid:violations'],
      channel: channel,
      fetch: _fetch,
    );
  }

  Future<MyViolations> _fetch() async {
    final items = <ContactViolation>[];
    ViolationPenalties penalties = ViolationPenalties.none;
    String? after;
    // Follow the cursor: the screen shows every violation of the 90 days.
    for (var page = 0; page < 10; page++) {
      final res = await api.get(
        ApiPaths.myViolations,
        query: {'limit': '50', 'after': ?after},
      );
      if (res is! Map) break;
      if (page == 0) penalties = _penaltiesFrom(res['penalties']);
      for (final item in res['items'] as List? ?? const []) {
        if (item is Map) items.add(violationFromJson(item.cast()));
      }
      after = res['next'] as String?;
      if (after == null) break;
    }
    return MyViolations(items: items, penalties: penalties);
  }

  @override
  Future<ContactViolation> appeal(String id, {String? note}) async {
    final trimmed = note?.trim();
    try {
      final res = await api.post(ApiPaths.appealViolation(id), {
        if (trimmed != null && trimmed.isNotEmpty) 'note': trimmed,
      });
      return violationFromJson((res as Map).cast());
    } on ApiException catch (e) {
      throw AppealException(switch (e.code) {
        'conflict' => AppealFailure.alreadyAppealed,
        'deadline_passed' => AppealFailure.deadlinePassed,
        'not_found' => AppealFailure.notFound,
        _ => AppealFailure.other,
      });
    }
  }
}

ViolationPenalties _penaltiesFrom(Object? json) {
  if (json is! Map) return ViolationPenalties.none;
  DateTime? at(String key) => DateTime.tryParse('${json[key] ?? ''}')?.toUtc();
  return ViolationPenalties(
    uploadSuspendedUntil: at('uploadSuspendedUntil'),
    ordersPausedUntil: at('ordersPausedUntil'),
  );
}

ContactViolation violationFromJson(Map<String, dynamic> j) => ContactViolation(
  id: j['id'] as String,
  createdAt: DateTime.parse(j['createdAt'] as String).toUtc(),
  source: j['source'] == 'text' ? ViolationSource.text : ViolationSource.image,
  kind: j['kind'] as String? ?? '',
  evidence: j['evidence'] as String? ?? '',
  level: (j['level'] as num?)?.toInt() ?? 1,
  status: j['status'] == 'voided'
      ? ViolationStatus.voided
      : ViolationStatus.active,
  appealStatus: switch (j['appealStatus']) {
    'pending' => AppealStatus.pending,
    'upheld' => AppealStatus.upheld,
    'voided' => AppealStatus.voided,
    _ => AppealStatus.none,
  },
  appealDeadline: DateTime.parse(j['appealDeadline'] as String).toUtc(),
);
