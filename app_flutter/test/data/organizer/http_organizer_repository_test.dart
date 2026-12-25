// test/data/organizer/http_organizer_repository_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/organizer/http_organizer_repository.dart';
import 'package:photobooking/data/organizer/organizer.dart';
import 'package:photobooking/data/organizer/organizer_repository.dart';

import '../http/mock_api.dart';
import '../http/studio_cluster_samples.dart';

/// An uploader that answers with ids the way `HttpMediaUploader` does.
class _IdUploader extends FakeMediaUploader {
  final purposesUsed = <ImagePurpose>[];
  int _n = 0;

  @override
  Stream<UploadEvent> upload(
    PickedImage image, {
    required String storagePath,
    required ImagePurpose purpose,
    String? chatId,
  }) async* {
    purposesUsed.add(purpose);
    final id = 'file${++_n}';
    yield UploadEvent.done(
      UploadedMedia(url: 'https://x.test/$id', storagePath: id, fileId: id),
    );
  }
}

const _img = PickedImage(path: '/tmp/a.jpg', name: 'a.jpg');

void main() {
  late FakeRealtimeChannel channel;
  late _IdUploader uploader;
  setUp(() {
    channel = FakeRealtimeChannel();
    uploader = _IdUploader();
  });

  HttpOrganizerRepository make(MockApi mock, {String? uid = 'org1'}) =>
      HttpOrganizerRepository(
        mock.api(),
        uid: uid,
        uploader: uploader,
        channel: channel,
        clock: () => DateTime.utc(2026, 12, 3, 5),
      );
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  test('becomeOrganizer with an avatar uploads it as avatar and sends avatarFileId', () async {
    final mock = MockApi({
      'PUT /v1/organizers/me': (r) {
        expect(jsonDecode(r.body), {
          'name': 'Bãi đá',
          'bio': 'Giới thiệu',
          'avatarFileId': 'file1',
        });
        return (200, organizerJson());
      },
    });
    final o = await make(mock).becomeOrganizer(
      name: 'Bãi đá',
      bio: 'Giới thiệu',
      avatar: _img,
    );
    expect(uploader.purposesUsed, [ImagePurpose.avatar]);
    expect(o?.id, 'org1');
  });

  test('becomeOrganizer without an avatar sends no avatarFileId', () async {
    final mock = MockApi({
      'PUT /v1/organizers/me': (r) {
        expect(jsonDecode(r.body), {'name': 'Bãi đá', 'bio': ''});
        return (200, organizerJson());
      },
    });
    await make(mock).becomeOrganizer(name: 'Bãi đá', bio: '');
    expect(uploader.purposesUsed, isEmpty);
  });

  test('claimSpot uploads each proof with purpose claim_proof and sends proofFileIds', () async {
    final mock = MockApi({
      'POST /v1/spot-claims': (r) {
        expect(r.headers['idempotency-key'], isNotEmpty);
        expect(jsonDecode(r.body), {
          'spotId': 's1',
          'proofFileIds': ['file1', 'file2'],
          'note': 'Tôi quản lý',
        });
        return (201, {'claimId': 'c1'});
      },
    });
    final id = await make(mock).claimSpot(
      spotId: 's1',
      proofs: [_img, _img],
      note: 'Tôi quản lý',
    );
    expect(id, 'c1');
    expect(uploader.purposesUsed, [ImagePurpose.claimProof, ImagePurpose.claimProof]);
  });

  test('claimSpot of a proposal sends the proposal and no spotId', () async {
    final mock = MockApi({
      'POST /v1/spot-claims': (r) {
        final body = jsonDecode(r.body) as Map<String, dynamic>;
        expect(body['proposal'], {'name': 'Bãi mới', 'address': 'Hà Nội'});
        expect(body.containsKey('spotId'), isFalse);
        expect(body['proofFileIds'], ['file1']);
        return (201, {'claimId': 'c2'});
      },
    });
    await make(mock).claimSpot(
      proposal: const SpotProposal(name: 'Bãi mới', address: 'Hà Nội'),
      proofs: [_img],
    );
  });

  test('a failed upload stops the claim before any call', () async {
    final mock = MockApi({});
    final repo = HttpOrganizerRepository(
      mock.api(),
      uid: 'org1',
      uploader: FakeMediaUploader()..failNames.add('a.jpg'),
      channel: channel,
    );
    await expectLater(
      repo.claimSpot(spotId: 's1', proofs: [_img]),
      throwsA(isA<OrganizerError>().having((e) => e.code, 'code', 'network')),
    );
    expect(mock.requests, isEmpty);
  });

  test('watchMine follows user:<uid>:organizer; not_found is null; signed out is null', () async {
    var has = false;
    final mock = MockApi({
      'GET /v1/organizers/me': (_) =>
          has ? (200, organizerJson()) : (404, apiError('not_found')),
    });
    final seen = <String?>[];
    final sub = make(mock).watchMine().listen((o) => seen.add(o?.id));
    await settle();
    expect(seen, [null]);
    expect(channel.listenersFor('user:org1:organizer'), 1);
    has = true;
    channel.emit(const ChangeEvent(topic: 'user:org1:organizer', kind: 'changed'));
    await settle();
    expect(seen, [null, 'org1']);
    await sub.cancel();
    expect(await make(MockApi(), uid: null).watchMine().first, isNull);
  });

  test('watch reads the public organizer on organizer:<uid>', () async {
    final mock = MockApi({
      'GET /v1/organizers/org2': (_) => (200, organizerPublicJson()),
    });
    final o = await make(mock).watch('org2').first;
    expect(o?.bio, 'Bãi đá sông Hồng');
    expect(channel.listenersFor('organizer:org2'), 0);
    expect(await make(mock).watch('a/b').first, isNull);
  });

  test('watchMyClaims lists mine=1, newest first, on user:<uid>:spot_claims', () async {
    final mock = MockApi({
      'GET /v1/spot-claims': (r) {
        expect(r.url.queryParameters, {'mine': '1'});
        return (
          200,
          {
            'items': [
              spotClaimJson(extra: {'id': 'old', 'createdAt': '2026-11-01T00:00:00.000Z'}),
              spotClaimJson(),
            ],
          },
        );
      },
    });
    final l = await make(mock).watchMyClaims().first;
    expect(l.map((c) => c.id), ['c1', 'old']);
  });

  test('updateManagedSpot sends only the given fields and never a cover', () async {
    final mock = MockApi({
      'PATCH /v1/spots/s1/managed': (r) {
        expect(jsonDecode(r.body), {
          'description': 'Mô tả',
          'tips': ['Đi sớm'],
          'openHours': {'start': '06:00', 'end': '18:00'},
          'access': {
            'type': 'ticket',
            'fees': [
              {'label': 'Người lớn', 'amountVnd': 70000},
            ],
            'note': '',
          },
        });
        return (200, {'id': 's1'});
      },
    });
    await make(mock).updateManagedSpot(
      's1',
      description: 'Mô tả',
      tips: ['Đi sớm'],
      cover: _img,
      openHours: const OpenHours(start: '06:00', end: '18:00'),
      access: const SpotAccess(
        type: SpotAccessType.ticket,
        fees: [AccessFee(label: 'Người lớn', amountVnd: 70000)],
      ),
    );
    expect(uploader.purposesUsed, isEmpty, reason: 'the API has no cover field');
  });

  test('clearAccess sends access null', () async {
    final mock = MockApi({
      'PATCH /v1/spots/s1/managed': (r) {
        expect(jsonDecode(r.body), {'access': null});
        return (200, {'id': 's1'});
      },
    });
    await make(mock).updateManagedSpot('s1', clearAccess: true);
  });

  test('saveResident puts the waiver, leaving a missing validUntil out; removeResident deletes', () async {
    final mock = MockApi({
      'PUT /v1/spots/s1/residents/an': (r) {
        expect(jsonDecode(r.body), {
          'waivesProvider': true,
          'waivesGuests': false,
          'maxGuests': null,
        });
        return (200, residentJson());
      },
      'DELETE /v1/spots/s1/residents/an': (_) => (204, null),
    });
    final repo = make(mock);
    await repo.saveResident(
      's1',
      const Resident(providerId: 'an', waivesProvider: true, waivesGuests: false),
    );
    await repo.removeResident('s1', 'an');
    expect(mock.calls.length, 2);
  });

  test('gate staff: list without removed rows, invites, respond, remove', () async {
    final mock = MockApi({
      'GET /v1/organizers/me/gate-staff': (_) => (
        200,
        {
          'items': [
            gateStaffJson(status: 'removed'),
            gateStaffJson(extra: {'staffUid': 'g2', 'invitedAt': '2026-11-01T00:00:00.000Z'}),
            gateStaffJson(status: 'active', extra: {'scansToday': 3}),
          ],
        },
      ),
      'GET /v1/gate-staff/invites': (_) => (
        200,
        {
          'items': [
            {
              'organizerId': 'org1',
              'organizerName': 'Bãi đá',
              'organizerAvatarUrl': null,
              'invitedAt': '2026-12-01T03:00:00.000Z',
            },
          ],
        },
      ),
      'POST /v1/organizers/me/gate-staff': (r) {
        expect(r.headers['idempotency-key'], isNotEmpty);
        expect(jsonDecode(r.body), {'target': '+84903000001'});
        return (201, gateStaffJson());
      },
      'POST /v1/organizers/org1/gate-staff/me/respond': (r) {
        expect(jsonDecode(r.body), {'accept': true});
        return (200, gateStaffJson(status: 'active'));
      },
      'DELETE /v1/organizers/me/gate-staff/g2': (_) => (204, null),
    });
    final repo = make(mock);
    final staff = await repo.watchGateStaff().first;
    expect(staff.map((g) => g.staffUid), ['gate1', 'g2']);
    expect(staff.first.scansOn('2026-12-03'), 3);
    final invites = await repo.watchMyGateInvites().first;
    expect(invites.single.organizerId, 'org1');
    expect(invites.single.staffUid, 'org1'.isEmpty ? '' : 'org1');
    await repo.inviteGateStaff('+84903000001');
    await repo.respondGateStaff('org1', accept: true);
    await repo.removeGateStaff('g2');
  });

  test('watchEntryDay follows entry_day:<event>_<day>; not_found is null', () async {
    final mock = MockApi({
      'GET /v1/entry-events/e1/days/2026-12-12': (_) => (
        200,
        {'eventId': 'e1', 'day': '2026-12-12', 'sold': 2, 'held': 0, 'closed': false},
      ),
    });
    final repo = make(mock);
    expect((await repo.watchEntryDay('e1', '2026-12-12').first)?.sold, 2);
    expect(await repo.watchEntryDay('e1', '2026-12-13').first, isNull);
  });

  test('closeEntryDay returns refunded and left and sends an Idempotency-Key', () async {
    final mock = MockApi({
      'POST /v1/entry-events/e1/days/2026-12-12/close': (r) {
        expect(r.headers['idempotency-key'], isNotEmpty);
        return (200, {'refunded': 3, 'left': 1});
      },
    });
    final r = await make(mock).closeEntryDay('e1', '2026-12-12');
    expect(r, (refunded: 3, left: 1));
  });

  test('server codes become OrganizerError with the field', () async {
    final mock = MockApi({
      'PUT /v1/organizers/me': (_) => (
        409,
        {...apiError('phone_required'), 'details': {'field': 'name'}},
      ),
    });
    try {
      await make(mock).becomeOrganizer(name: 'x', bio: '');
      fail('no error');
    } on OrganizerError catch (e) {
      expect(e.code, 'phone_required');
      expect(e.field, 'name');
    }
  });
}
