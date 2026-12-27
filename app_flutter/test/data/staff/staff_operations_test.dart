import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/staff/staff_paths.dart';
import 'package:photobooking/data/viewpoints/viewpoint_wire.dart';
import 'package:yaml/yaml.dart';

/// What must stay on the dashboard (#444 "Ranh giới điện thoại"), by the
/// contract's `operationId`.
const _forbidden = {
  // Money out.
  'approvePayout',
  'resumePayout',
  'executePayout',
  'retryRefund',
  'markRefundManual',
  'resolveDispute',
  'assignUnmatchedTransfer',
  'refundUnmatchedTransfer',
  'dismissUnmatchedTransfer',
  // Accounts.
  'banAccount',
  'liftSuspension',
  'suspendAccount',
  // Identity papers.
  'getVerificationForReview',
  'reviewVerification',
  'reinstateVerification',
  // Second approvals, roles, configuration.
  'decideStaffApproval',
  'cancelStaffApproval',
  'setStaffRole',
  'resetStaffMfa',
  'proposeConfigChange',
};

/// The table "Bề mặt API app được dùng" of #444, and nothing else.
const _allowed = {
  'GET /v1/staff/me',
  'GET /v1/staff/overview/queues',
  'GET /v1/staff/support/counts',
  'GET /v1/staff/support/threads',
  'GET /v1/staff/support/threads/{id}',
  'POST /v1/staff/support/threads/{id}/assign',
  'POST /v1/staff/support/threads/{id}/reply',
  'POST /v1/staff/support/threads/{id}/notes',
  'POST /v1/staff/support/threads/{id}/close',
  'GET /v1/staff/reports',
  'GET /v1/staff/reports/{targetKey}',
  'GET /v1/staff/reports/{targetKey}/context',
  'POST /v1/staff/reports/{targetKey}/decide',
  'GET /v1/staff/disputes',
  'GET /v1/staff/disputes/counts',
  'GET /v1/staff/disputes/{id}',
  'GET /v1/staff/awards',
  'GET /v1/staff/awards/counts',
  'GET /v1/staff/awards/{awardId}',
  'POST /v1/staff/awards/{awardId}/review',
  'GET /v1/staff/payouts',
  'GET /v1/staff/payouts/counts',
  'GET /v1/staff/payouts/{payoutId}',
  'POST /v1/staff/payouts/{payoutId}/hold',
  'GET /v1/staff/refunds',
  'GET /v1/staff/refunds/counts',
  'GET /v1/staff/refunds/{refundId}',
  'GET /v1/staff/verifications',
  'GET /v1/staff/verifications/counts',
  'POST /v1/staff/platform/file-urls',
};

String _call((String, String) operation) => '${operation.$1} ${operation.$2}';

/// The Dart files under [dirs], without comment lines.
Map<String, String> _sources(List<String> dirs) => {
  for (final dir in dirs)
    for (final f in Directory(dir).listSync(recursive: true))
      if (f is File && f.path.endsWith('.dart'))
        f.path: f
            .readAsLinesSync()
            .where((line) => !line.trimLeft().startsWith('//'))
            .join('\n'),
};

void main() {
  final paths =
      (loadYaml(File('test/data/contracts/openapi.yaml').readAsStringSync())
              as YamlMap)['paths']
          as YamlMap;
  final callOf = <String, String>{
    for (final MapEntry(key: path, value: item) in paths.entries)
      for (final MapEntry(key: method, value: op) in (item as YamlMap).entries)
        if (op is YamlMap && op['operationId'] != null)
          op['operationId'] as String: '${'$method'.toUpperCase()} $path',
  };
  final declared = apiOperations.map(_call).toSet();
  final staffSources = _sources(['lib/data/staff', 'lib/features/staff']);

  for (final id in _forbidden) {
    test('$id stays on the dashboard', () {
      // A renamed operation must be renamed here, not silently allowed.
      expect(callOf, contains(id));
      expect(declared, isNot(contains(callOf[id])));

      // Nor may a path be put together by hand: `'${...}/approve'`. The ends
      // an allowed call has too (`/review`, `/assign`) say nothing.
      final end = callOf[id]!.split('/').last;
      if (end.startsWith('{') || _allowed.any((c) => c.endsWith('/$end'))) {
        return;
      }
      for (final MapEntry(key: file, value: source) in staffSources.entries) {
        expect(
          RegExp('/${RegExp.escape(end)}\\b').hasMatch(source),
          isFalse,
          reason: '$file builds a path that ends in /$end',
        );
      }
    });
  }

  test('the phone declares exactly the agreed staff calls', () {
    expect(staffOperations.map(_call).toSet(), _allowed);
    expect(staffOperations, hasLength(_allowed.length));
  });

  test('every /v1/staff call belongs to S23 or to the S29 tools', () {
    final known = {
      ...staffOperations.map(_call),
      ...viewpointOperations.map(_call),
    };
    expect(
      declared.where((c) => c.contains(' /v1/staff/') && !known.contains(c)),
      isEmpty,
    );
  });

  test('staff paths are written in one file per slice', () {
    expect(
      {
        for (final MapEntry(key: file, value: source) in _sources([
          'lib',
        ]).entries)
          if (source.contains('/v1/staff')) file,
      },
      {
        'lib/data/staff/staff_paths.dart',
        'lib/data/viewpoints/viewpoint_wire.dart',
      },
    );
  });

  test('no permanent ban, revocation, business papers or one person\'s '
      'verification', () {
    for (final MapEntry(key: file, value: source) in _sources([
      'lib',
    ]).entries) {
      expect(source, isNot(contains('business_doc')), reason: file);
    }
    final words = RegExp(r'\b(ban|banned|revoke)\b|\$verifications/');
    for (final MapEntry(key: file, value: source) in staffSources.entries) {
      expect(words.stringMatch(source), isNull, reason: file);
    }
  });

  test('nothing internal is stored on the phone or logged', () {
    final storing = RegExp(
      'shared_preferences|SharedPreferences|sharedPreferences|path_provider|'
      'cached_network_image|CachedNetwork|NetworkPhoto|flutter_cache_manager|'
      r'\bFile\(|writeAs|sqflite|secure_storage|\bprint\(|debugPrint|'
      r'\blog\(|[aA]nalytics',
    );
    for (final MapEntry(key: file, value: source) in staffSources.entries) {
      expect(storing.stringMatch(source), isNull, reason: file);
    }
  });
}
