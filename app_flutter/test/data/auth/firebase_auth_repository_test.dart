import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/services.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mocktail/mocktail.dart';
import 'package:photobooking/data/auth/auth_error.dart';
import 'package:photobooking/data/auth/auth_repository.dart';

class _Fb extends Mock implements FacebookAuth {}

class _Auth extends Mock implements fb.FirebaseAuth {}

class _Google extends Mock implements GoogleSignIn {}

class _Credential extends Mock implements fb.UserCredential {}

class _User extends Mock implements fb.User {}

void main() {
  test('a native Facebook SDK failure becomes a typed AuthException', () async {
    final facebook = _Fb();
    when(() => facebook.login(permissions: any(named: 'permissions')))
        .thenThrow(
          PlatformException(code: 'FAILED', message: 'client token missing'),
        );
    final repo = FirebaseAuthRepository(
      auth: _Auth(),
      google: _Google(),
      facebook: facebook,
    );
    await expectLater(repo.signInWithFacebook(), throwsA(isA<AuthException>()));
  });

  group('Sign in with Apple', () {
    setUpAll(() => registerFallbackValue(fb.AppleAuthProvider()));

    FirebaseAuthRepository repo(_Auth auth) =>
        FirebaseAuthRepository(auth: auth, google: _Google(), facebook: _Fb());

    test('signs in through AppleAuthProvider with email and name', () async {
      final auth = _Auth();
      final cred = _Credential();
      final user = _User();
      when(() => user.uid).thenReturn('apple-uid');
      when(() => user.email).thenReturn('x@privaterelay.appleid.com');
      when(() => user.displayName).thenReturn(null);
      when(() => user.photoURL).thenReturn(null);
      when(() => cred.user).thenReturn(user);
      when(() => auth.signInWithProvider(any())).thenAnswer((_) async => cred);

      final signedIn = await repo(auth).signInWithApple();

      expect(signedIn.uid, 'apple-uid');
      final provider =
          verify(() => auth.signInWithProvider(captureAny())).captured.single
              as fb.AppleAuthProvider;
      expect(provider.scopes, containsAll(['email', 'name']));
    });

    test('a cancelled Apple sheet is AuthError.cancelled', () async {
      final auth = _Auth();
      when(() => auth.signInWithProvider(any()))
          .thenThrow(fb.FirebaseAuthException(code: 'canceled'));
      await expectLater(
        repo(auth).signInWithApple(),
        throwsA(
          isA<AuthException>().having(
            (e) => e.error,
            'error',
            AuthError.cancelled,
          ),
        ),
      );
    });
  });
}
