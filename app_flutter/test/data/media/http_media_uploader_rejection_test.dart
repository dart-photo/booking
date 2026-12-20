import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:photobooking/data/media/http_media_uploader.dart';
import 'package:photobooking/data/media/image_compressor.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/upload_rejected.dart';

import '../http/mock_api.dart';

const _picked = PickedImage(path: '/picked/a.jpg', name: 'a.jpg');

class _Compressor implements ImageCompressor {
  @override
  Future<CompressedImage> compress(
    PickedImage source,
    ImagePurpose purpose,
  ) async {
    final dir = await Directory.systemTemp.createTemp('upload_reject_');
    final f = File('${dir.path}/upload.jpg')..writeAsBytesSync([1, 2, 3]);
    return CompressedImage(path: f.path, width: 10, height: 10, sizeBytes: 3);
  }
}

Map<String, MockHandler> _routes(Map<String, Object?> fileAfterComplete) => {
  'POST /v1/files': (_) => (
    201,
    {
      'fileId': 'f1',
      'upload': {'url': 'http://store.test/u', 'fields': <String, Object?>{}},
    },
  ),
  'POST /v1/files/f1/complete': (_) => (200, <String, Object?>{}),
  'GET /v1/files/f1': (_) => (200, fileAfterComplete),
};

HttpMediaUploader _uploader(MockApi api) => HttpMediaUploader(
  api: api.api(),
  compressor: _Compressor(),
  uploadClient: MockClient((_) async => http.Response('', 204)),
  pollDelay: (_) => Duration.zero,
);

void main() {
  test(
    'failed with failure contact_info is UploadRejected.contactInfo',
    () async {
      final api = MockApi(
        _routes({
          'fileId': 'f1',
          'status': 'failed',
          'failure': 'contact_info',
        }),
      );
      await expectLater(
        _uploader(api)
            .upload(_picked, storagePath: 'x', purpose: ImagePurpose.portfolio)
            .toList(),
        throwsA(
          isA<UploadRejected>().having(
            (e) => e.kind,
            'kind',
            UploadRejection.contactInfo,
          ),
        ),
      );
    },
  );

  test('a blocked file is also a contact-info refusal', () async {
    final api = MockApi(_routes({'fileId': 'f1', 'status': 'blocked'}));
    await expectLater(
      _uploader(api)
          .upload(_picked, storagePath: 'x', purpose: ImagePurpose.avatar)
          .toList(),
      throwsA(isA<UploadRejected>()),
    );
  });

  test('another failure stays an ordinary error', () async {
    final api = MockApi(
      _routes({'fileId': 'f1', 'status': 'failed', 'failure': 'unreadable'}),
    );
    await expectLater(
      _uploader(api)
          .upload(_picked, storagePath: 'x', purpose: ImagePurpose.avatar)
          .toList(),
      throwsA(isA<StateError>()),
    );
  });

  test(
    'upload_suspended on createFile is UploadRejected.suspended(until)',
    () async {
      final api = MockApi({
        'POST /v1/files': (_) => (
          403,
          {
            ...apiError('upload_suspended'),
            'details': {'until': '2026-12-20T13:31:00.000Z'},
          },
        ),
      });
      await expectLater(
        _uploader(api)
            .upload(_picked, storagePath: 'x', purpose: ImagePurpose.share)
            .toList(),
        throwsA(
          isA<UploadRejected>()
              .having((e) => e.kind, 'kind', UploadRejection.suspended)
              .having(
                (e) => e.until,
                'until',
                DateTime.utc(2026, 12, 20, 13, 31),
              ),
        ),
      );
    },
  );

  test('chatId is sent with the create request, and only when given', () async {
    final api = MockApi(
      _routes({'fileId': 'f1', 'status': 'ready', 'url': 'https://cdn/x.jpg'}),
    );
    await _uploader(api)
        .upload(
          _picked,
          storagePath: 'x',
          purpose: ImagePurpose.chat,
          chatId: 'c9',
        )
        .toList();
    final body = jsonDecode(api.requests.first.body) as Map<String, dynamic>;
    expect(body['chatId'], 'c9');
    expect(body['purpose'], 'chat');

    final api2 = MockApi(
      _routes({'fileId': 'f1', 'status': 'ready', 'url': 'https://cdn/x.jpg'}),
    );
    await _uploader(api2)
        .upload(_picked, storagePath: 'x', purpose: ImagePurpose.avatar)
        .toList();
    final body2 = jsonDecode(api2.requests.first.body) as Map<String, dynamic>;
    expect(body2.containsKey('chatId'), isFalse);
  });
}
