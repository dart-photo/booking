// lib/data/award/http_award_repository.dart
import 'package:photobooking/data/award/award.dart';
import 'package:photobooking/data/award/award_repository.dart';
import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';

/// `AwardRepository` over the booking-be API (#52). Proofs are file ids (R9):
/// `AwardDraft.proofPaths` holds the ids `HttpMediaUploader` returned as its
/// storage path. Live lists follow `user:<uid>:awards` and
/// `photographer:<id>:awards`; writes throw [AwardError] with the server code.
class HttpAwardRepository implements AwardRepository {
  HttpAwardRepository(this._api, {this.channel});
  final ApiClient _api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw AwardError(e.code);
    }
  }

  Award? _award(Object? json) {
    if (json is! Map) return null;
    final m = json.cast<String, dynamic>();
    final result = AwardResult.fromCode(m['result']);
    final created = DateTime.tryParse(m['createdAt'] as String? ?? '');
    if (result == null || created == null) return null;
    return Award(
      id: m['id'] as String,
      photographerId: m['photographerId'] as String,
      competition: m['competition'] as String,
      year: m['year'] as int,
      category: m['category'] as String?,
      result: result,
      workPostId: m['workPostId'] as String?,
      status: AwardStatus.fromCode(m['status']),
      reviewNote: m['reviewNote'] as String?,
      createdAt: created.toUtc(),
    );
  }

  List<Award> _awards(Object? json) {
    final items = json is Map && json['items'] is List
        ? json['items'] as List
        : const [];
    return [for (final i in items) ?_award(i)];
  }

  Future<Map<String, dynamic>?> _photographerAwards(String id) async {
    try {
      final json = await _api.get(ApiPaths.photographerAwards(id));
      return json is Map ? json.cast<String, dynamic>() : null;
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  }

  @override
  Stream<List<Award>> watchMine(String uid) => watchQuery(
    topics: ['user:$uid:awards'],
    channel: channel,
    fetch: () async => _awards(await _api.get(ApiPaths.myAwards)),
  );

  @override
  Stream<List<Award>> watchApproved(String photographerId) => watchQuery(
    topics: ['photographer:$photographerId:awards'],
    channel: channel,
    fetch: () async => _awards(await _photographerAwards(photographerId)),
  );

  @override
  Stream<AwardTier?> watchTier(String uid) => watchQuery(
    topics: ['photographer:$uid:awards'],
    channel: channel,
    fetch: () async {
      final tier = (await _photographerAwards(uid))?['tier'];
      if (tier is! Map) return null;
      final since = tier['artistSince'];
      return AwardTier(
        providerType: ProviderType.fromCode(tier['providerType']),
        approvedCount: tier['approvedAwardCount'] as int? ?? 0,
        artistSince: since is String ? DateTime.tryParse(since)?.toUtc() : null,
        verified: tier['verified'] == true,
      );
    },
  );

  @override
  Future<AwardDraft?> loadDraft(String awardId) async {
    final Object? json;
    try {
      json = await _api.get(ApiPaths.award(awardId));
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      throw AwardError(e.code);
    }
    final a = _award(json);
    final proof = json is Map ? json['proof'] : null;
    // Only the owner gets the proof back; anyone else has nothing to edit.
    if (a == null || proof is! Map) return null;
    return AwardDraft(
      awardId: a.id,
      competition: a.competition,
      year: a.year,
      category: a.category,
      result: a.result,
      workPostId: a.workPostId,
      proofPaths: [
        for (final f in (proof['fileIds'] as List? ?? const []))
          if (f is String) f,
      ],
      proofLinks: [
        for (final l in (proof['links'] as List? ?? const []))
          if (l is String) l,
      ],
    );
  }

  Map<String, Object?> _body(AwardDraft d) => {
    'competition': d.competition,
    'year': d.year,
    'category': d.category,
    'result': d.result.code,
    'workPostId': d.workPostId,
    'proofFiles': d.proofPaths,
    'proofLinks': d.proofLinks,
  };

  @override
  Future<void> create(AwardDraft d) => _guard(
    () => _api.post(ApiPaths.awards, {
      'id': d.awardId,
      ..._body(d),
    }, idempotencyKey: d.awardId),
  );

  @override
  Future<void> update(AwardDraft d) =>
      _guard(() => _api.patch(ApiPaths.award(d.awardId), _body(d)));

  @override
  Future<void> delete(String awardId) =>
      _guard(() => _api.delete(ApiPaths.award(awardId)));

  /// The HTTP uploader names files itself (the path is not used); kept for the port.
  @override
  String proofPath(String uid, String awardId, String fileId) =>
      'awardProofs/$uid/$awardId/$fileId';
}
