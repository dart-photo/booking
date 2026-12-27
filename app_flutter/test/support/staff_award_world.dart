// test/support/staff_award_world.dart
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:photobooking/data/staff/staff_file_repository.dart';

import '../data/http/mock_api.dart';
import 'staff_world.dart';

/// Records which files were asked for; the link never arrives, so no test
/// downloads anything.
class RecordingStaffFiles implements StaffFileRepository {
  final asked = <(StaffFileKind, String, String)>[];

  @override
  Future<StaffFileUrl> open(
    StaffFileKind kind, {
    required String entityId,
    required String fileId,
  }) {
    asked.add((kind, entityId, fileId));
    return Completer<StaffFileUrl>().future;
  }
}

/// One award as the server answers `GET /v1/staff/awards/{id}`.
Map<String, Object?> awardJson(
  String id, {
  String status = 'pending',
  String? reviewedBy,
  String photographerName = 'Hoàng Vũ',
  int approvedCount = 1,
  bool verified = false,
  List<String> files = const ['01A.jpg', '01B.pdf'],
  List<(String, String)> links = const [
    ('https://worldphoto.org/2025', 'worldphoto.org'),
  ],
}) => {
  'id': id,
  'photographerId': 'p1',
  'photographerName': photographerName,
  'providerType': 'individual',
  'approvedCount': approvedCount,
  'competition': 'Sony World $id',
  'year': 2025,
  'category': 'Kiến trúc',
  'result': 'finalist',
  'status': status,
  'submittedAt': '2026-12-26T07:00:00.000Z',
  'wait': {'unit': 'days', 'value': 1, 'late': false},
  'verified': verified,
  'workPost': {'id': 'w1', 'title': 'Mái ngói Hội An', 'imageUrl': null},
  'files': files,
  'fileIds': [for (var i = 0; i < files.length; i++) '$id-f$i'],
  'links': [
    for (final (url, host) in links) {'url': url, 'host': host},
  ],
  'reviewNote': null,
  'reviewedBy': reviewedBy,
  'reviewedByName': null,
  'reviewedAt': null,
  'history': const <Object?>[],
};

/// The server's award queue (S23.07).
class FakeAwardDesk {
  FakeAwardDesk(this.world) {
    _on('GET', '', (r) {
      final rows = [
        for (final a in awards.values)
          if (a['status'] == 'pending') a,
      ];
      final from = int.parse(r.url.queryParameters['after'] ?? '0');
      final to = from + pageSize;
      return (
        200,
        {
          'items': [...rows.skip(from).take(pageSize)],
          'next': to < rows.length ? '$to' : null,
        },
      );
    });
  }

  final FakeStaffWorld world;
  final awards = <String, Map<String, Object?>>{};
  int pageSize = 100;

  /// Every request fails like a phone without network.
  bool offline = false;

  /// The next review is stored, but its answer is lost.
  bool loseAnswer = false;

  /// The next review never reaches the server.
  bool loseRequest = false;

  /// The network stays away after the lost review.
  bool thenOffline = false;

  /// What the server refuses every review with.
  (int, String)? refuse;

  static const _root = '/v1/staff/awards';

  void _on(String method, String path, MockHandler handler) {
    world.api.routes['$method $_root$path'] = (request) {
      if (offline) throw http.ClientException('down');
      return handler(request);
    };
  }

  void add(Map<String, Object?> award) {
    final id = award['id']! as String;
    awards[id] = award;
    _on('GET', '/$id', (_) {
      final a = awards[id];
      return a == null ? (404, apiError('not_found')) : (200, a);
    });
    _on('POST', '/$id/review', (r) {
      if (loseRequest) {
        loseRequest = false;
        offline = thenOffline;
        throw http.ClientException('lost');
      }
      if (refuse case (final status, final code)?) {
        return (status, apiError(code));
      }
      if (awards[id]?['status'] != 'pending') {
        return (409, apiError('conflict'));
      }
      final status = switch (bodyOf(r)['action']) {
        'approve' => 'approved',
        'reject' => 'rejected',
        _ => 'needs_info',
      };
      awards[id] = {...awards[id]!, 'status': status, 'reviewedBy': world.uid};
      if (loseAnswer) {
        loseAnswer = false;
        offline = thenOffline;
        throw http.ClientException('lost');
      }
      return (200, {'status': status});
    });
  }

  List<http.Request> get reviews => [
    for (final r in world.api.requests)
      if (r.url.path.endsWith('/review')) r,
  ];

  static Map<String, dynamic> bodyOf(http.Request r) =>
      jsonDecode(r.body) as Map<String, dynamic>;
}
