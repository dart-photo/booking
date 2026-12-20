import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:photobooking/data/app_check/app_check_token_source.dart';

class _MockAppCheck extends Mock implements FirebaseAppCheck {}

void main() {
  test('StaticAppCheckTokenSource returns its value', () async {
    expect(await const StaticAppCheckTokenSource('t').token(), 't');
    expect(await const StaticAppCheckTokenSource(null).token(), isNull);
  });

  test('NoAppCheckTokenSource returns null', () async {
    expect(await const NoAppCheckTokenSource().token(), isNull);
    expect(
      await const NoAppCheckTokenSource().token(forceRefresh: true),
      isNull,
    );
  });

  group('FirebaseAppCheckTokenSource', () {
    late _MockAppCheck appCheck;
    setUp(() => appCheck = _MockAppCheck());

    test('returns the SDK token', () async {
      when(() => appCheck.getToken(false)).thenAnswer((_) async => 'ac');
      final source = FirebaseAppCheckTokenSource(appCheck: appCheck);
      expect(await source.token(), 'ac');
    });

    test('forwards forceRefresh', () async {
      when(() => appCheck.getToken(true)).thenAnswer((_) async => 'fresh');
      final source = FirebaseAppCheckTokenSource(appCheck: appCheck);
      expect(await source.token(forceRefresh: true), 'fresh');
      verify(() => appCheck.getToken(true)).called(1);
    });

    test('a FirebaseException gives null, never throws (G8)', () async {
      when(
        () => appCheck.getToken(any()),
      ).thenThrow(FirebaseException(plugin: 'app-check', message: 'throttled'));
      final source = FirebaseAppCheckTokenSource(appCheck: appCheck);
      expect(await source.token(), isNull);
    });

    test('any other error gives null too', () async {
      when(() => appCheck.getToken(any())).thenThrow(StateError('no app'));
      final source = FirebaseAppCheckTokenSource(appCheck: appCheck);
      expect(await source.token(forceRefresh: true), isNull);
    });
  });
}
