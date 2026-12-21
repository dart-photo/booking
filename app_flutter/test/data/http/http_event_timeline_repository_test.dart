import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/events/event_repository.dart';
import 'package:photobooking/data/events/event_timeline.dart';
import 'package:photobooking/data/events/http_event_timeline_repository.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';

import '../events/openapi_schema_check.dart';
import 'mock_api.dart';

Map<String, Object?> _item(String id, {String status = 'visible'}) => {
  'postId': id,
  'source': 'explicit',
  'moderatedBy': null,
  'authorId': 'u2',
  'authorName': 'Lan',
  'imageUrl': 'https://cdn.test/$id.jpg',
  'imageW': 800,
  'imageH': 600,
  'imageCount': 1,
  'isHost': false,
  'status': status,
  'addedAt': '2026-12-02T00:00:00.000Z',
};

class _ShareUploader implements MediaUploader {
  int n = 0;
  final purposes = <ImagePurpose>[];

  @override
  Stream<UploadEvent> upload(
    PickedImage image, {
    required String storagePath,
    required ImagePurpose purpose,
    String? chatId,
  }) async* {
    purposes.add(purpose);
    n++;
    yield UploadEvent.done(
      UploadedMedia(
        url: 'https://cdn.test/f$n.jpg',
        storagePath: 'f$n',
        fileId: 'f$n',
        width: 800,
        height: 600,
      ),
    );
  }

  @override
  Future<void> delete(String storagePath) async {}
}

void main() {
  late FakeRealtimeChannel channel;
  late _ShareUploader uploader;
  final contract = OpenApiSchemaCheck();

  setUp(() {
    channel = FakeRealtimeChannel();
    uploader = _ShareUploader();
  });

  HttpEventTimelineRepository make(MockApi mock) => HttpEventTimelineRepository(
    api: mock.api(),
    uid: 'u1',
    uploader: uploader,
    channel: channel,
  );

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  const image = PickedImage(path: '/tmp/a.jpg', name: 'a.jpg');

  test('page sends status and cursor and parses next', () async {
    final body = {
      'items': [_item('p1', status: 'pending')],
      'next': 'N2',
    };
    expect(contract.validate('TimelinePage', body), isEmpty);
    final mock = MockApi({
      'GET /v1/events/e1/timeline': (_) => (200, body),
    });
    final page = await make(mock).page(
      'e1',
      status: TimelineStatus.pending,
      cursor: 'N1',
      limit: 5,
    );
    expect(mock.requests.single.url.queryParameters, {
      'status': 'pending',
      'after': 'N1',
      'limit': '5',
    });
    expect(page.items.single.postId, 'p1');
    expect(page.cursor, 'N2');
  });

  test('page maps a refusal to EventError', () async {
    final mock = MockApi({
      'GET /v1/events/e1/timeline': (_) => (403, apiError('permission_denied')),
    });
    await expectLater(
      make(mock).page('e1'),
      throwsA(
        isA<EventError>().having((e) => e.code, 'code', 'permission_denied'),
      ),
    );
  });

  test('watchPendingCount refetches on event:e1:timeline_pending', () async {
    var count = 1;
    final mock = MockApi({
      'GET /v1/events/e1/timeline/pending-count': (_) => (
        200,
        {'count': count},
      ),
    });
    final seen = <int>[];
    final sub = make(mock).watchPendingCount('e1').listen(seen.add);
    await settle();
    expect(seen, [1]);
    expect(channel.listenersFor('event:e1:timeline_pending'), 1);
    count = 2;
    channel.emit(
      const ChangeEvent(topic: 'event:e1:timeline_pending', kind: 'changed'),
    );
    await settle();
    expect(seen.last, 2);
    await sub.cancel();
  });

  test('watchPendingCount is 0 for someone who may not see it', () async {
    final mock = MockApi({
      'GET /v1/events/e1/timeline/pending-count': (_) => (
        403,
        apiError('permission_denied'),
      ),
    });
    expect(await make(mock).watchPendingCount('e1').first, 0);
  });

  test('share uploads with purpose share then posts files', () async {
    final mock = MockApi({
      'POST /v1/events/e1/timeline/posts': (r) => (
        200,
        {'postId': (jsonDecode(r.body) as Map)['postId']},
      ),
    });
    final id = await make(mock).share(
      'e1',
      images: [image, image],
      caption: 'Đẹp quá',
    );
    expect(uploader.purposes, [ImagePurpose.share, ImagePurpose.share]);
    final body = jsonDecode(mock.requests.single.body) as Map<String, Object?>;
    expect(body['postId'], id);
    expect(body['caption'], 'Đẹp quá');
    expect(body['images'], [
      {'fileId': 'f1', 'w': 800, 'h': 600},
      {'fileId': 'f2', 'w': 800, 'h': 600},
    ]);
    expect(contract.validate('ShareEventPostRequest', body), isEmpty);
  });

  test('share deletes uploaded files when the call is refused', () async {
    final mock = MockApi({
      'POST /v1/events/e1/timeline/posts': (_) => (
        403,
        apiError('permission_denied'),
      ),
      'DELETE /v1/files/f1': (_) => (204, null),
      'DELETE /v1/files/f2': (_) => (204, null),
    });
    await expectLater(
      make(mock).share('e1', images: [image, image], caption: ''),
      throwsA(isA<EventError>()),
    );
    expect(mock.calls, contains('DELETE /v1/files/f1'));
    expect(mock.calls, contains('DELETE /v1/files/f2'));
  });

  test('share maps contact_leak to EventError with field caption and deletes the files (be#153)', () async {
    final mock = MockApi({
      'POST /v1/events/e1/timeline/posts': (_) => (
        422,
        {
          ...apiError('contact_leak'),
          'details': {'field': 'caption'},
        },
      ),
      'DELETE /v1/files/f1': (_) => (204, null),
    });
    await expectLater(
      make(mock).share('e1', images: [image], caption: 'zalo 0901234567'),
      throwsA(
        isA<EventError>()
            .having((e) => e.code, 'code', 'contact_leak')
            .having((e) => e.field, 'field', 'caption'),
      ),
    );
    expect(mock.calls, contains('DELETE /v1/files/f1'));
  });

  test('share keeps the files when the answer is lost', () async {
    final mock = MockApi({
      'POST /v1/events/e1/timeline/posts': (_) => (500, apiError('internal')),
    });
    await expectLater(
      make(mock).share('e1', images: [image], caption: ''),
      throwsA(isA<EventError>()),
    );
    expect(mock.calls.where((c) => c.startsWith('DELETE')), isEmpty);
  });

  test('moderate posts postId and action', () async {
    final mock = MockApi({
      'POST /v1/events/e1/timeline/moderation': (_) => (204, null),
    });
    await make(mock).moderate('e1', 'p1', TimelineAction.approve);
    final body = jsonDecode(mock.requests.single.body) as Map<String, Object?>;
    expect(body, {'postId': 'p1', 'action': 'approve'});
    expect(contract.validate('ModerateEventTimelineRequest', body), isEmpty);
  });
}
