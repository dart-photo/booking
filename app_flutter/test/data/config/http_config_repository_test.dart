import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/config/app_config.dart';
import 'package:photobooking/data/config/config_providers.dart';
import 'package:photobooking/data/config/config_repository.dart';
import 'package:photobooking/data/config/http_config_repository.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/test_config.dart';

final _base = Uri.parse('http://api.test/base/');
Uri _uriFor(String path) => _base.replace(path: '/base$path');

String _body([void Function(Map<String, Object?>)? edit]) {
  final json = snapshotConfigJson();
  edit?.call(json);
  return jsonEncode(json);
}

http.Response _ok(String body, {String etag = '"v1"'}) => http.Response.bytes(
  utf8.encode(body),
  200,
  headers: {'etag': etag, 'content-type': 'application/json; charset=utf-8'},
);

void main() {
  late List<http.Request> requests;
  late SharedPreferences prefs;

  Future<HttpConfigRepository> repo(
    Future<http.Response> Function(http.Request) handler, {
    Map<String, Object> cache = const {},
  }) async {
    SharedPreferences.setMockInitialValues(cache);
    prefs = await SharedPreferences.getInstance();
    return HttpConfigRepository(
      uriFor: _uriFor,
      prefs: prefs,
      client: MockClient((r) {
        requests.add(r);
        return handler(r);
      }),
    );
  }

  setUp(() => requests = []);

  test('first load fetches, parses and stores the body and the etag', () async {
    final r = await repo((_) async => _ok(_body()));
    final c = await r.load();
    expect(c, snapshotConfig());
    expect(requests.single.url.toString(), 'http://api.test/base/v1/config');
    expect(requests.single.headers.containsKey('if-none-match'), isFalse);
    expect(prefs.getString(HttpConfigRepository.bodyKey), _body());
    expect(prefs.getString(HttpConfigRepository.etagKey), '"v1"');
  });

  test('second load with a cache returns it without a request', () async {
    final r = await repo(
      (_) async => fail('no request expected'),
      cache: {
        HttpConfigRepository.bodyKey: _body((j) => j['banks'] = []),
        HttpConfigRepository.etagKey: '"v1"',
      },
    );
    final c = await r.load();
    expect(c.banks, isEmpty);
    expect(requests, isEmpty);
  });

  test('refresh sends if-none-match and keeps the cache on 304', () async {
    final cached = _body();
    final r = await repo(
      (_) async => http.Response('', 304, headers: {'etag': '"v1"'}),
      cache: {
        HttpConfigRepository.bodyKey: cached,
        HttpConfigRepository.etagKey: '"v1"',
      },
    );
    expect(await r.refresh(), isNull);
    expect(requests.single.headers['if-none-match'], '"v1"');
    expect(prefs.getString(HttpConfigRepository.bodyKey), cached);
    expect(prefs.getString(HttpConfigRepository.etagKey), '"v1"');
  });

  test('refresh stores a new body and etag on 200', () async {
    final newer = _body((j) => (j['banks']! as List).removeLast());
    final r = await repo(
      (_) async => _ok(newer, etag: '"v2"'),
      cache: {
        HttpConfigRepository.bodyKey: _body(),
        HttpConfigRepository.etagKey: '"v1"',
      },
    );
    final c = await r.refresh();
    expect(c!.banks, hasLength(19));
    expect(prefs.getString(HttpConfigRepository.bodyKey), newer);
    expect(prefs.getString(HttpConfigRepository.etagKey), '"v2"');
    expect((await r.load()).banks, hasLength(19));
  });

  test('no cache and no network throws ConfigLoadException', () async {
    final r = await repo((_) async => throw http.ClientException('offline'));
    await expectLater(
      r.load(),
      throwsA(
        isA<ConfigLoadException>()
            .having((e) => e.status, 'status', 0)
            .having((e) => e.code, 'code', 'network'),
      ),
    );
  });

  test(
    'no cache and a timeout throws ConfigLoadException(0, network)',
    () async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      final r = HttpConfigRepository(
        uriFor: _uriFor,
        prefs: prefs,
        timeout: const Duration(milliseconds: 10),
        client: MockClient((_) => Completer<http.Response>().future),
      );
      await expectLater(
        r.load(),
        throwsA(
          isA<ConfigLoadException>().having((e) => e.code, 'code', 'network'),
        ),
      );
    },
  );

  test('no cache and a 500 throws ConfigLoadException(500, ...)', () async {
    final r = await repo(
      (_) async => http.Response('{"code":"internal","message":"x"}', 500),
    );
    await expectLater(
      r.load(),
      throwsA(
        isA<ConfigLoadException>()
            .having((e) => e.status, 'status', 500)
            .having((e) => e.code, 'code', 'internal'),
      ),
    );
    expect(prefs.getString(HttpConfigRepository.bodyKey), isNull);
  });

  test(
    'a 200 body that does not parse is ConfigLoadException(invalid_body)',
    () async {
      final r = await repo((_) async => _ok(_body((j) => j['version'] = 2)));
      await expectLater(
        r.load(),
        throwsA(
          isA<ConfigLoadException>().having(
            (e) => e.code,
            'code',
            'invalid_body',
          ),
        ),
      );
      expect(prefs.getString(HttpConfigRepository.bodyKey), isNull);
    },
  );

  test(
    'a cache plus a failing refresh keeps the cache and returns null',
    () async {
      final cached = _body();
      final r = await repo(
        (_) async => http.Response('', 503),
        cache: {
          HttpConfigRepository.bodyKey: cached,
          HttpConfigRepository.etagKey: '"v1"',
        },
      );
      expect(await r.refresh(), isNull);
      expect(prefs.getString(HttpConfigRepository.bodyKey), cached);
      expect(await r.load(), snapshotConfig());
    },
  );

  for (final (name, cached) in [
    ('corrupt', '{not json'),
    ('older-schema', _body((j) => j['version'] = 0)),
  ]) {
    test('a $name cache is dropped and the network is used', () async {
      final r = await repo(
        (_) async => _ok(_body(), etag: '"v3"'),
        cache: {
          HttpConfigRepository.bodyKey: cached,
          HttpConfigRepository.etagKey: '"old"',
        },
      );
      expect(await r.load(), snapshotConfig());
      expect(requests.single.headers.containsKey('if-none-match'), isFalse);
      expect(prefs.getString(HttpConfigRepository.etagKey), '"v3"');
    });
  }

  test('no bearer token is sent', () async {
    final r = await repo((_) async => _ok(_body()));
    await r.load();
    expect(requests.single.headers.containsKey('authorization'), isFalse);
  });

  group('bootstrapConfig', () {
    late AppConfig saved;
    setUp(() => saved = AppConfig.current);
    tearDown(() => AppConfig.use(saved));

    test(
      'sets AppConfig.current from the cache and refreshes in the background '
      'without swapping it mid-session',
      () async {
        final served = Completer<void>();
        final r = await repo(
          (_) async {
            served.complete();
            return _ok(_body((j) => j['banks'] = []), etag: '"v2"');
          },
          cache: {
            HttpConfigRepository.bodyKey: _body(),
            HttpConfigRepository.etagKey: '"v1"',
          },
        );
        AppConfig.debugReset();
        final c = await bootstrapConfig(r);
        expect(AppConfig.current, same(c));
        expect(c.banks, hasLength(20));
        await served.future;
        await pumpEventQueue();
        expect(requests.single.headers['if-none-match'], '"v1"');
        // The running session keeps its values; the next launch gets the new.
        expect(AppConfig.current.banks, hasLength(20));
        expect(prefs.getString(HttpConfigRepository.etagKey), '"v2"');
        expect((await r.load()).banks, isEmpty);
      },
    );

    test('no cache and no network leaves current unset and throws', () async {
      final r = await repo((_) async => throw http.ClientException('offline'));
      AppConfig.debugReset();
      await expectLater(
        bootstrapConfig(r),
        throwsA(isA<ConfigLoadException>()),
      );
      expect(AppConfig.isLoaded, isFalse);
    });
  });

  test(
    'provider selection: the API repository on the configured base URL',
    () async {
      SharedPreferences.setMockInitialValues({});
      final p = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          backendConfigProvider.overrideWithValue(BackendConfig(_base)),
          sharedPreferencesProvider.overrideWithValue(p),
        ],
      );
      addTearDown(container.dispose);
      expect(
        container.read(configRepositoryProvider),
        isA<HttpConfigRepository>(),
      );
    },
  );
}
