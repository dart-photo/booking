import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/staff_file_repository.dart';
import 'package:photobooking/features/staff/widgets/ephemeral_image.dart';

import '../../../support/screen_host.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8'
  'AAAAASUVORK5CYII=',
);

class _Client extends Fake implements HttpClient {
  _Client(this.statusOf);

  /// The storage's answer to the n-th download (from 1); null = no network.
  final int? Function(int n) statusOf;
  final downloads = <Uri>[];

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    downloads.add(url);
    final status = statusOf(downloads.length);
    if (status == null) throw const SocketException('down');
    return _Request(status);
  }
}

class _Request extends Fake implements HttpClientRequest {
  _Request(this.status);
  final int status;

  @override
  HttpHeaders get headers => _Headers();
  @override
  Future<HttpClientResponse> close() async => _Response(status);
}

class _Headers extends Fake implements HttpHeaders {}

class _Response extends Fake implements HttpClientResponse {
  _Response(this.statusCode);

  @override
  final int statusCode;
  @override
  int get contentLength => _png.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  Future<E> drain<E>([E? futureValue]) =>
      SynchronousFuture<E>(futureValue as E);
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.value(_png).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
}

class _Files implements StaffFileRepository {
  _Files(this.now);

  DateTime Function() now;
  final asked = <(StaffFileKind, String, String)>[];
  Object? error;
  Completer<void>? gate;

  @override
  Future<StaffFileUrl> open(
    StaffFileKind kind, {
    required String entityId,
    required String fileId,
  }) async {
    asked.add((kind, entityId, fileId));
    final n = asked.length;
    await gate?.future;
    if (error case final e?) throw e;
    return StaffFileUrl(
      url: Uri.parse('https://files.test/$fileId?link=$n'),
      expiresAt: now().add(const Duration(minutes: 5)),
    );
  }
}

void main() {
  late DateTime now;
  late _Files files;

  setUp(() {
    now = DateTime.utc(2026, 12, 27, 8);
    files = _Files(() => now);
    imageCache
      ..clear()
      ..clearLiveImages();
  });

  Widget app({bool shown = true, String fileId = 'f1', double width = 100}) =>
      screenApp(
        overrides: [
          staffFileRepositoryProvider.overrideWithValue(files),
          clockProvider.overrideWithValue(() => now),
        ],
        home: Center(
          child: SizedBox(
            width: width,
            height: 80,
            child: shown
                ? EphemeralImage(
                    kind: StaffFileKind.disputeEvidence,
                    entityId: 'd1',
                    fileId: fileId,
                    semanticLabel: 'Bằng chứng 1',
                  )
                : null,
          ),
        ),
      );

  /// Downloads and decoding run outside the test's fake time.
  Future<void> load(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
  }

  void imageTest(
    String name,
    int? Function(int n) statusOf,
    Future<void> Function(WidgetTester tester, _Client storage) body,
  ) => testWidgets(name, (tester) async {
    final storage = _Client(statusOf);
    debugNetworkImageHttpClientProvider = () => storage;
    try {
      await body(tester, storage);
    } finally {
      debugNetworkImageHttpClientProvider = null;
    }
  });

  final retry = find.byType(PhotoRetryTile);
  bool shows(WidgetTester tester) =>
      tester.any(find.byType(RawImage)) &&
      tester.widget<RawImage>(find.byType(RawImage)).image != null;

  void expectNothingKept() {
    expect(imageCache.currentSize, 0);
    expect(imageCache.liveImageCount, 0);
    expect(imageCache.pendingImageCount, 0);
  }

  imageTest(
    'one link and one download, decoded at the shown size, then gone '
    'from memory',
    (_) => 200,
    (tester, storage) async {
      await tester.pumpWidget(app());
      await load(tester);

      expect(shows(tester), isTrue);
      expect(find.bySemanticsLabel('Bằng chứng 1'), findsOneWidget);
      expect(files.asked, [(StaffFileKind.disputeEvidence, 'd1', 'f1')]);
      expect(storage.downloads, hasLength(1));
      final image = tester.widget<Image>(find.byType(Image)).image;
      expect((image as ResizeImage).width, 100 * tester.view.devicePixelRatio);

      // A rebuild or a new size asks for nothing more.
      await tester.pumpWidget(app(width: 200));
      await load(tester);
      expect(files.asked, hasLength(1));
      expect(storage.downloads, hasLength(1));

      await tester.pumpWidget(app(shown: false));
      await load(tester);
      expectNothingKept();
    },
  );

  imageTest(
    'a public photo needs no link and leaves nothing in memory either',
    (_) => 200,
    (tester, storage) async {
      final url = Uri.parse('https://photos.test/1');
      Widget photo({required bool shown}) => screenApp(
        overrides: [staffFileRepositoryProvider.overrideWithValue(files)],
        home: Center(
          child: SizedBox(
            width: 100,
            height: 80,
            child: shown
                ? EphemeralImage.public(url: url, semanticLabel: 'Ảnh')
                : null,
          ),
        ),
      );
      await tester.pumpWidget(photo(shown: true));
      await load(tester);
      expect(shows(tester), isTrue);
      expect(files.asked, isEmpty);
      expect(storage.downloads, [url]);

      await tester.pumpWidget(photo(shown: false));
      await load(tester);
      expectNothingKept();
    },
  );

  imageTest(
    'removed while it loads: nothing is downloaded or kept',
    (_) => 200,
    (tester, storage) async {
      files.gate = Completer();
      await tester.pumpWidget(app());
      await tester.pumpWidget(app(shown: false));
      files.gate!.complete();
      await load(tester);
      expect(storage.downloads, isEmpty);
      expectNothingKept();
    },
  );

  imageTest(
    'removed during the download: the picture is not kept',
    (_) => 200,
    (tester, storage) async {
      await tester.pumpWidget(app());
      await tester.pump();
      await tester.pump();
      await tester.pumpWidget(app(shown: false));
      await load(tester);
      expectNothingKept();
    },
  );

  imageTest('another file drops the first one', (_) => 200, (
    tester,
    storage,
  ) async {
    await tester.pumpWidget(app());
    await load(tester);
    await tester.pumpWidget(app(fileId: 'f2'));
    await load(tester);
    expect(shows(tester), isTrue);
    expect([for (final (_, _, file) in files.asked) file], ['f1', 'f2']);
    expect(imageCache.liveImageCount, 1);
  });

  imageTest(
    'a dead link is renewed once by itself',
    (n) => n == 1 ? 403 : 200,
    (tester, storage) async {
      await tester.pumpWidget(app());
      await load(tester);
      expect(shows(tester), isTrue);
      expect(files.asked, hasLength(2));
      expect(storage.downloads, hasLength(2));
    },
  );

  imageTest(
    'still dead: "Thử lại", which asks for a new link',
    (n) => n < 3 ? 403 : 200,
    (tester, storage) async {
      await tester.pumpWidget(app());
      await load(tester);
      expect(retry, findsOneWidget);
      expect(files.asked, hasLength(2));

      await tester.tap(retry);
      await load(tester);
      expect(shows(tester), isTrue);
      expect(files.asked, hasLength(3));
    },
  );

  imageTest(
    'a dropped connection: "Thử lại" reuses the live link',
    (n) => n == 1 ? null : 200,
    (tester, storage) async {
      await tester.pumpWidget(app());
      await load(tester);
      expect(retry, findsOneWidget);
      expect(files.asked, hasLength(1));

      await tester.tap(retry);
      await load(tester);
      expect(shows(tester), isTrue);
      expect(files.asked, hasLength(1), reason: 'every link is logged');
      expect(storage.downloads.toSet(), hasLength(1));
    },
  );

  imageTest(
    '"Thử lại" after the five minutes asks for a new link',
    (n) => n == 1 ? null : 200,
    (tester, storage) async {
      await tester.pumpWidget(app());
      await load(tester);
      now = now.add(const Duration(minutes: 5));
      await tester.tap(retry);
      await load(tester);
      expect(shows(tester), isTrue);
      expect(files.asked, hasLength(2));
    },
  );

  imageTest('no link: "Thử lại", nothing downloaded', (_) => 200, (
    tester,
    storage,
  ) async {
    files.error = const ApiException(404, 'not_found');
    await tester.pumpWidget(app());
    await load(tester);
    expect(retry, findsOneWidget);
    expect(storage.downloads, isEmpty);

    files.error = null;
    await tester.tap(retry);
    await load(tester);
    expect(shows(tester), isTrue);
  });
}
