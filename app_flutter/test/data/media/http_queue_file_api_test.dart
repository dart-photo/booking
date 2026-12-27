// test/data/media/http_queue_file_api_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/media/http_queue_file_api.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/queue_file_api.dart';

import '../http/mock_api.dart';

final _malformed = throwsA(
  isA<ApiException>().having((e) => e.code, 'code', ApiException.malformed),
);

// The store POST is covered through `HttpStaffViewpointsRepository`.
void main() {
  test('createPhotoFile sends the purpose of the queue and its key', () async {
    final mock = MockApi({
      'POST /v1/files': (_) => (
        201,
        {
          'fileId': 'f1',
          'upload': {
            'url': 'https://store.test/up',
            'fields': {'key': 'k'},
          },
        },
      ),
    });
    final t = await HttpQueueFileApi(mock.api()).createPhotoFile(
      purpose: ImagePurpose.spotPhoto,
      sizeBytes: 9,
      idempotencyKey: 'k1',
    );
    expect(t.fileId, 'f1');
    expect(mock.requests.single.headers['idempotency-key'], 'k1');
    expect(jsonDecode(mock.requests.single.body), {
      'purpose': 'spot_photo',
      'contentType': 'image/jpeg',
      'size': 9,
    });
  });

  test('fileTicketFromJson and fileStateFromJson', () {
    Map<String, dynamic> json({
      Object? url = 'https://store.test/up',
      Object? policy = 'p',
    }) => {
      'fileId': 'f1',
      'upload': {
        'url': url,
        'fields': {'key': 'k', 'policy': policy},
      },
    };
    final t = fileTicketFromJson(json());
    expect(t.url, Uri.parse('https://store.test/up'));
    expect(t.fields, {'key': 'k', 'policy': 'p'});
    expect(() => fileTicketFromJson(json(url: 'up')), _malformed);
    expect(() => fileTicketFromJson(json(url: 1)), _malformed);
    expect(() => fileTicketFromJson(json(policy: 1)), _malformed);
    expect(() => fileTicketFromJson(null), _malformed);
    expect(
      fileStateFromJson({'id': 'f1', 'status': 'processing'}),
      FileState.processing,
    );
    expect(() => fileStateFromJson({'id': 'f1', 'status': 'x'}), _malformed);
    expect(() => fileStateFromJson({'id': 'f1'}), _malformed);
  });
}
