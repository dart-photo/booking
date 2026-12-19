import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mocktail/mocktail.dart';

import 'package:photobooking/data/auth/auth_error.dart';
import 'package:photobooking/data/auth/auth_repository.dart';

class _MockAuth extends Mock implements fb.FirebaseAuth {}

class _MockUser extends Mock implements fb.User {}

class _MockInfo extends Mock implements fb.UserInfo {}

class _MockCredential extends Mock implements fb.UserCredential {}

class _MockGoogle extends Mock implements GoogleSignIn {}

class _MockFacebook extends Mock implements FacebookAuth {}

class _FakeAuthCredential extends Fake implements fb.AuthCredential {}

class _Assertion extends Fake implements fb.MultiFactorAssertion {}

class _Resolver extends Fake implements fb.MultiFactorResolver {
  _Resolver(this.hints, this.result);
  @override
  final List<fb.MultiFactorInfo> hints;
  final fb.UserCredential result;
  final resolved = <fb.MultiFactorAssertion>[];
  Object? failWith;

  @override
  Future<fb.UserCredential> resolveSignIn(
    fb.MultiFactorAssertion assertion,
  ) async {
    resolved.add(assertion);
    final f = failWith;
    if (f != null) throw f;
    return result;
  }
}

class _MfaException extends Fake
    implements fb.FirebaseAuthMultiFactorException {
  _MfaException(this.resolver);
  @override
  final fb.MultiFactorResolver resolver;
}

const _totp = fb.TotpMultiFactorInfo(
  factorId: 'totp',
  enrollmentTimestamp: 1,
  uid: 'enroll-1',
);
const _phone = fb.PhoneMultiFactorInfo(
  displayName: null,
  enrollmentTimestamp: 1,
  factorId: 'phone',
  uid: 'enroll-2',
  phoneNumber: '+84900000000',
);

void main() {
  late _MockAuth auth;
  late _MockUser user;
  late _MockCredential credential;
  late List<(String, String)> asked;
  late FirebaseAuthRepository repo;

  setUpAll(() => registerFallbackValue(_FakeAuthCredential()));

  setUp(() {
    auth = _MockAuth();
    user = _MockUser();
    credential = _MockCredential();
    asked = [];
    when(() => credential.user).thenReturn(user);
    when(() => user.uid).thenReturn('u1');
    when(() => user.email).thenReturn('a@b.vn');
    when(() => user.displayName).thenReturn('An');
    when(() => user.photoURL).thenReturn(null);
    when(() => user.getIdToken(any())).thenAnswer((_) async => 'token');
    repo = FirebaseAuthRepository(
      auth: auth,
      google: _MockGoogle(),
      facebook: _MockFacebook(),
      totpAssertion: (id, code) async {
        asked.add((id, code));
        return _Assertion();
      },
    );
  });

  void signInNeeds(_Resolver resolver) => when(
    () => auth.signInWithEmailAndPassword(
      email: any(named: 'email'),
      password: any(named: 'password'),
    ),
  ).thenThrow(_MfaException(resolver));

  test('signInWithEmail with a TOTP-enrolled account throws '
      'SecondFactorRequired', () async {
    signInNeeds(_Resolver([_phone, _totp], credential));
    await expectLater(
      repo.signInWithEmail('a@b.vn', 'secret-123'),
      throwsA(isA<SecondFactorRequired>()),
    );
  });

  test('reauthenticate of a TOTP-enrolled account throws SecondFactorRequired '
      'and the code refreshes the token', () async {
    final info = _MockInfo();
    when(() => info.providerId).thenReturn('password');
    when(() => auth.currentUser).thenReturn(user);
    when(() => user.providerData).thenReturn([info]);
    final resolver = _Resolver([_totp], credential);
    when(() => user.reauthenticateWithCredential(any()))
        .thenThrow(_MfaException(resolver));
    Object? thrown;
    try {
      await repo.reauthenticate(password: 'secret-123');
    } catch (e) {
      thrown = e;
    }
    expect(thrown, isA<SecondFactorRequired>());
    await (thrown! as SecondFactorRequired).challenge.verify('123456');
    verify(() => user.getIdToken(true)).called(1);
  });

  test('verify with the right code resolves the sign-in with the TOTP '
      'hint uid and the code', () async {
    final resolver = _Resolver([_phone, _totp], credential);
    signInNeeds(resolver);
    SecondFactorRequired? required;
    try {
      await repo.signInWithEmail('a@b.vn', 'secret-123');
    } on SecondFactorRequired catch (e) {
      required = e;
    }
    final signedIn = await required!.challenge.verify('123456');
    expect(asked, [('enroll-1', '123456')]);
    expect(resolver.resolved, hasLength(1));
    expect(signedIn.uid, 'u1');
  });

  test('a wrong code is AuthError.invalidCode', () async {
    final resolver = _Resolver([_totp], credential)
      ..failWith = fb.FirebaseAuthException(code: 'invalid-verification-code');
    signInNeeds(resolver);
    SecondFactorRequired? required;
    try {
      await repo.signInWithEmail('a@b.vn', 'secret-123');
    } on SecondFactorRequired catch (e) {
      required = e;
    }
    await expectLater(
      required!.challenge.verify('000000'),
      throwsA(
        isA<AuthException>().having(
          (e) => e.error,
          'error',
          AuthError.invalidCode,
        ),
      ),
    );
  });

  test('a phone-only hint is AuthError.unknown', () async {
    signInNeeds(_Resolver([_phone], credential));
    await expectLater(
      repo.signInWithEmail('a@b.vn', 'secret-123'),
      throwsA(
        isA<AuthException>().having((e) => e.error, 'error', AuthError.unknown),
      ),
    );
  });

  test(
    'FakeAuthRepository.totpCode gates sign-in and reauthenticate',
    () async {
      final fake = FakeAuthRepository();
      await fake.registerWithEmail('a@b.vn', 'password1', 'An');
      await fake.signOut();
      fake.totpCode = '123456';
      SecondFactorRequired? required;
      try {
        await fake.signInWithEmail('a@b.vn', 'password1');
      } on SecondFactorRequired catch (e) {
        required = e;
      }
      expect(fake.currentUser, isNull);
      await expectLater(
        required!.challenge.verify('111111'),
        throwsA(isA<AuthException>()),
      );
      await required.challenge.verify('123456');
      expect(fake.currentUser?.email, 'a@b.vn');
      await expectLater(
        fake.reauthenticate(password: 'password1'),
        throwsA(isA<SecondFactorRequired>()),
      );
    },
  );
}
