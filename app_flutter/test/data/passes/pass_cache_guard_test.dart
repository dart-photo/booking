import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/passes/pass_providers.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late StreamController<AuthUser?> auth;
  late SharedPreferences prefs;
  late ProviderContainer c;

  Future<void> start(Map<String, Object> initial) async {
    SharedPreferences.setMockInitialValues(initial);
    prefs = await SharedPreferences.getInstance();
    auth = StreamController<AuthUser?>();
    c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authStateProvider.overrideWith((ref) => auth.stream),
      ],
    );
    c.listen(passCacheGuardProvider, (_, _) {});
    await _settle();
  }

  tearDown(() async {
    c.dispose();
    await auth.close();
  });

  test('keeps the owner codes while auth is still loading', () async {
    await start({'pass.b1': 'CODE', passCacheOwnerKey: 'u1'});
    expect(prefs.getString('pass.b1'), 'CODE');
  });

  test('keeps the codes when the same owner signs in again', () async {
    await start({'pass.b1': 'CODE', passCacheOwnerKey: 'u1'});
    auth.add(const AuthUser(uid: 'u1'));
    await _settle();
    expect(prefs.getString('pass.b1'), 'CODE');
  });

  test('sign-out removes every cached pass and the owner', () async {
    await start({});
    auth.add(const AuthUser(uid: 'u1'));
    await _settle();
    await prefs.setString('pass.b1', 'CODE1');
    await prefs.setString('pass.r9', 'CODE2');
    await prefs.setString('themeMode', 'dark');
    auth.add(null);
    await _settle();
    expect(prefs.getKeys().where((k) => k.startsWith('pass.')), isEmpty);
    expect(prefs.getString(passCacheOwnerKey), isNull);
    expect(prefs.getString('themeMode'), 'dark');
  });

  test('switching account removes the previous user codes', () async {
    await start({'pass.b1': 'CODE', passCacheOwnerKey: 'u1'});
    auth.add(const AuthUser(uid: 'u2'));
    await _settle();
    expect(prefs.getString('pass.b1'), isNull);
    expect(prefs.getString(passCacheOwnerKey), 'u2');
  });

  test('leftovers from an install without an owner are removed', () async {
    await start({'pass.b1': 'OLD'});
    auth.add(null);
    await _settle();
    expect(prefs.getString('pass.b1'), isNull);
  });
}
