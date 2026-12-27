// test/data/spot_walks/spot_walk_wire_test.dart
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walk_wire.dart';
import 'package:yaml/yaml.dart';

import '../http/contract_schema.dart';
import 'spot_walk_fixtures.dart';

Matcher get _malformed => throwsA(
  isA<ApiException>()
      .having((e) => e.status, 'status', 200)
      .having((e) => e.code, 'code', ApiException.malformed),
);

MyFeeRewards _rewards({required int cap, required int granted}) =>
    myFeeRewardsFromJson(feeRewardsJson(cap: cap, granted: granted));

/// Runs [body] and returns what it wrote through `debugPrint`.
List<String> _logged(void Function() body) {
  final lines = <String>[];
  final original = debugPrint;
  debugPrint = (message, {wrapWidth}) => lines.add(message ?? '');
  try {
    body();
  } finally {
    debugPrint = original;
  }
  return lines;
}

void main() {
  final row = spotWalkJson();

  test('the fixtures follow the contract', () {
    golden(row, 'SpotWalk');
    golden(feeRewardsJson(), 'MyFeeRewards');
  });

  test('the enums hold exactly the codes of the contract', () {
    final doc =
        loadYaml(File('test/data/contracts/openapi.yaml').readAsStringSync())
            as YamlMap;
    final schemas = (doc['components'] as YamlMap)['schemas'] as YamlMap;
    List<Object?> codes(String schema) =>
        ((schemas[schema] as YamlMap)['enum'] as YamlList).toList();
    expect([for (final k in SpotWalkKind.values) k.code], codes('SpotWalkKind'));
    expect([
      for (final s in SpotWalkStatus.values) s.code,
    ], codes('SpotWalkStatus'));
    expect([
      for (final r in SpotWalkReason.values) r.code,
    ], codes('SpotWalkReason'));
    final item = (schemas['FeeRewardItem'] as YamlMap)['properties'] as YamlMap;
    expect([
      for (final s in FeeRewardStatus.values) s.code,
    ], ((item['status'] as YamlMap)['enum'] as YamlList).toList());
  });

  test('a new walk: absent facts stay null', () {
    final w = spotWalkFromJson(row);
    expect(w.id, 'w1');
    expect(w.clientId, 'c1');
    expect(w.kind, SpotWalkKind.newSpot);
    expect(w.status, SpotWalkStatus.processing);
    expect(w.name, 'Vườn thử nghiệm');
    expect(w.createdAt, DateTime.utc(2026, 12, 22, 3));
    expect(
      [
        w.targetSpotId,
        w.reason,
        w.existingSpotId,
        w.spotId,
        w.processedAt,
        w.reward,
      ],
      everyElement(isNull),
    );
  });

  test('a decided walk carries its outcome', () {
    final w = spotWalkFromJson({
      ...row,
      'kind': 'refine_border',
      'status': 'needs_review',
      'targetSpotId': 's1',
      'spotId': 's2',
      'processedAt': '2026-12-22T03:05:00.000Z',
      'reward': {'status': 'revoked'},
    });
    expect(w.kind, SpotWalkKind.refineBorder);
    expect(w.status, SpotWalkStatus.needsReview);
    expect(w.targetSpotId, 's1');
    expect(w.spotId, 's2');
    expect(w.processedAt, DateTime.utc(2026, 12, 22, 3, 5));
    expect(w.reward, FeeRewardStatus.revoked);
  });

  test('a known reason is read; an unknown one is "other"', () {
    final known = spotWalkFromJson({
      ...row,
      'status': 'rejected',
      'reason': 'already_exists',
      'existingSpotId': 's9',
    });
    expect(known.reason, SpotWalkReason.alreadyExists);
    expect(known.existingSpotId, 's9');
    expect(
      spotWalkFromJson({
        ...row,
        'status': 'rejected',
        'reason': 'a_new_reason',
      }).reason,
      SpotWalkReason.other,
    );
  });

  test('an unknown status, kind or reward, or a missing id is malformed', () {
    for (final bad in <Map<String, Object?>>[
      {'status': 'a_new_status'},
      {'kind': 'a_new_kind'},
      {
        'reward': {'status': 'a_new_status'},
      },
      {'id': null},
      {'createdAt': 'yesterday'},
    ]) {
      expect(
        () => spotWalkFromJson({...row, ...bad}),
        _malformed,
        reason: '$bad',
      );
    }
  });

  test('a page drops and reports only the row it cannot read', () {
    late SpotWalkPage page;
    final lines = _logged(
      () => page = spotWalkPageFromJson({
        'items': [
          row,
          {...row, 'id': 'w2', 'status': 'a_new_status'},
          {...row, 'id': 'w3'},
        ],
        'next': 'cur',
      }),
    );
    expect(page.items.map((w) => w.id), ['w1', 'w3']);
    expect(page.next, 'cur');
    expect(lines.single, contains('w2'));
    expect(lines.single, isNot(contains(row['name'] as String)));
  });

  test('a page without items is malformed, not empty', () {
    expect(() => spotWalkPageFromJson({'next': null}), _malformed);
    expect(() => spotWalkPageFromJson(null), _malformed);
  });

  test('rewards: a zero cap is off, a reached cap is a full month', () {
    expect(_rewards(cap: 0, granted: 0).enabled, isFalse);
    expect(_rewards(cap: 0, granted: 0).monthFull, isFalse);
    expect(_rewards(cap: 3, granted: 2).monthFull, isFalse);
    expect(_rewards(cap: 3, granted: 3).monthFull, isTrue);
    final r = myFeeRewardsFromJson(
      feeRewardsJson(available: 2, active: false),
    );
    expect(r.available, 2);
    expect(r.active, isFalse);
    expect(() => myFeeRewardsFromJson({'available': 1}), _malformed);
  });

  test('lookup hits keep the order of the server', () {
    final hits = spotLookupFromJson({
      'items': [
        {'spotId': 'b', 'name': 'B', 'walkNeeded': true, 'byBorder': false},
        {'spotId': 'a', 'name': 'A', 'walkNeeded': false, 'byBorder': false},
      ],
    });
    expect(hits, const [
      SpotLookupHit(
        spotId: 'b',
        name: 'B',
        walkNeeded: true,
        byBorder: false,
      ),
      SpotLookupHit(
        spotId: 'a',
        name: 'A',
        walkNeeded: false,
        byBorder: false,
      ),
    ]);
  });

  test('equality is by value', () {
    expect(spotWalkFromJson(row), spotWalkFromJson({...row}));
    expect(
      spotWalkFromJson(row),
      isNot(spotWalkFromJson({...row, 'status': 'published'})),
    );
  });

  test('toString never shows the name or the place', () {
    expect('${spotWalkFromJson(row)}', isNot(contains(row['name'] as String)));
    const hit = SpotLookupHit(
      spotId: 's-near-me',
      name: 'Công viên thử',
      walkNeeded: true,
      byBorder: true,
    );
    expect('$hit', 'SpotLookupHit(<redacted>)');
  });
}
