import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:photobooking/data/auth/auth_error.dart';
import 'package:photobooking/data/auth/staff_role.dart';

export 'package:photobooking/data/auth/staff_role.dart';

class AuthUser {
  const AuthUser({
    required this.uid,
    this.email,
    this.displayName,
    this.photoUrl,
  });
  final String uid;
  final String? email;
  final String? displayName;
  final String? photoUrl;

  AuthUser copyWithName(String name) =>
      AuthUser(uid: uid, email: email, displayName: name, photoUrl: photoUrl);
}

/// The second step of a sign-in (or re-authentication) for an account with a
/// TOTP factor.
abstract class SecondFactorChallenge {
  /// Finishes the sign-in with the 6-digit [code]; throws
  /// `AuthException(AuthError.invalidCode)` when it is wrong.
  Future<AuthUser> verify(String code);
}

/// Thrown by a sign-in or [AuthRepository.reauthenticate] when Firebase wants
/// the TOTP code before it finishes.
class SecondFactorRequired implements Exception {
  const SecondFactorRequired(this.challenge);
  final SecondFactorChallenge challenge;
  @override
  String toString() => 'SecondFactorRequired';
}

/// Builds the assertion for the enrolled TOTP factor [enrollmentId].
typedef TotpAssertionFactory = Future<fb.MultiFactorAssertion> Function(
  String enrollmentId,
  String code,
);

/// How the current user proves who they are again before a sensitive change.
enum ReauthMethod { password, google, facebook, apple }

abstract class AuthRepository {
  Stream<AuthUser?> authStateChanges();
  AuthUser? get currentUser;
  Future<AuthUser> signInWithEmail(String email, String password);
  Future<AuthUser> registerWithEmail(
    String email,
    String password,
    String displayName,
  );

  /// Throws [AuthException] with [AuthError.cancelled] when the user backs out.
  Future<AuthUser> signInWithGoogle();
  Future<AuthUser> signInWithFacebook();

  /// Sign in with Apple (App Store guideline 4.8: required next to Google and
  /// Facebook on iOS); the login screen offers it on iOS only.
  Future<AuthUser> signInWithApple();
  Future<void> signOut();

  /// From the current user's sign-in providers; null when signed out.
  ReauthMethod? get reauthMethod;

  /// Signs the current user in again (password for email accounts, else the
  /// provider flow), then refreshes the ID token so callables see a new
  /// `auth_time`. Throws [AuthException] (cancelled, wrongPassword, network,
  /// unknown).
  Future<void> reauthenticate({String? password});

  /// The staff role in the signed-in user's ID token claims; null when signed
  /// out, no claim, an unknown value, or the token cannot be read.
  Future<StaffRole?> staffRole();
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    fb.FirebaseAuth? auth,
    GoogleSignIn? google,
    FacebookAuth? facebook,
    TotpAssertionFactory? totpAssertion,
  }) : _auth = auth ?? fb.FirebaseAuth.instance,
       _google = google ?? GoogleSignIn.instance,
       _facebook = facebook ?? FacebookAuth.instance,
       _totpAssertion =
           totpAssertion ?? fb.TotpMultiFactorGenerator.getAssertionForSignIn;

  final fb.FirebaseAuth _auth;
  final GoogleSignIn _google;
  final FacebookAuth _facebook;
  final TotpAssertionFactory _totpAssertion;
  bool _googleReady = false;

  /// The TOTP challenge of [e]; a phone-only account cannot continue here.
  SecondFactorRequired _secondFactor(
    fb.FirebaseAuthMultiFactorException e, {
    Future<void> Function(fb.UserCredential)? afterResolved,
  }) {
    final resolver = e.resolver;
    final hint = resolver.hints.where((h) => h.factorId == 'totp').firstOrNull;
    if (hint == null) throw const AuthException(AuthError.unknown);
    return SecondFactorRequired(
      _TotpChallenge(
        resolver: resolver,
        enrollmentId: hint.uid,
        assertion: _totpAssertion,
        map: _map,
        afterResolved: afterResolved,
      ),
    );
  }

  AuthUser _map(fb.User u) => AuthUser(
    uid: u.uid,
    email: u.email,
    displayName: u.displayName,
    photoUrl: u.photoURL,
  );

  @override
  Stream<AuthUser?> authStateChanges() =>
      _auth.authStateChanges().map((u) => u == null ? null : _map(u));

  @override
  AuthUser? get currentUser {
    final u = _auth.currentUser;
    return u == null ? null : _map(u);
  }

  @override
  Future<AuthUser> signInWithEmail(String email, String password) async {
    try {
      final c = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return _map(c.user!);
    } on fb.FirebaseAuthMultiFactorException catch (e) {
      throw _secondFactor(e);
    } catch (e) {
      throw AuthException(mapAuthException(e));
    }
  }

  @override
  Future<AuthUser> registerWithEmail(
    String email,
    String password,
    String displayName,
  ) async {
    try {
      final c = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await c.user!.updateDisplayName(displayName);
      return _map(c.user!).copyWithName(displayName);
    } catch (e) {
      throw AuthException(mapAuthException(e));
    }
  }

  Future<fb.AuthCredential> _googleCredential() async {
    final GoogleSignInAccount account;
    try {
      if (!_googleReady) {
        await _google.initialize();
        _googleReady = true;
      }
      account = await _google.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthException(AuthError.cancelled);
      }
      throw const AuthException(AuthError.unknown);
    }
    return fb.GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
    );
  }

  @override
  Future<AuthUser> signInWithGoogle() async {
    final cred = await _googleCredential();
    try {
      final c = await _auth.signInWithCredential(cred);
      return _map(c.user!);
    } on fb.FirebaseAuthMultiFactorException catch (e) {
      throw _secondFactor(e);
    } catch (e) {
      throw AuthException(mapAuthException(e));
    }
  }

  Future<fb.AuthCredential> _facebookCredential() async {
    final LoginResult result;
    try {
      result = await _facebook.login(
        permissions: const ['email', 'public_profile'],
      );
    } catch (_) {
      throw const AuthException(AuthError.unknown);
    }
    if (result.status == LoginStatus.cancelled) {
      throw const AuthException(AuthError.cancelled);
    }
    final token = result.accessToken?.tokenString;
    if (result.status != LoginStatus.success || token == null) {
      throw const AuthException(AuthError.unknown);
    }
    return fb.FacebookAuthProvider.credential(token);
  }

  @override
  Future<AuthUser> signInWithFacebook() async {
    final cred = await _facebookCredential();
    try {
      final c = await _auth.signInWithCredential(cred);
      return _map(c.user!);
    } on fb.FirebaseAuthMultiFactorException catch (e) {
      throw _secondFactor(e);
    } catch (e) {
      throw AuthException(mapAuthException(e));
    }
  }

  /// Apple's sheet asks for email and name; Firebase verifies the identity
  /// token natively, so booking-be needs no change.
  static fb.AppleAuthProvider _appleProvider() => fb.AppleAuthProvider()
    ..addScope('email')
    ..addScope('name');

  /// The codes FlutterFire uses when the user closes Apple's sheet.
  static bool _appleCancelled(Object e) =>
      e is fb.FirebaseAuthException &&
      (e.code == 'canceled' || e.code == 'web-context-canceled');

  @override
  Future<AuthUser> signInWithApple() async {
    try {
      final c = await _auth.signInWithProvider(_appleProvider());
      return _map(c.user!);
    } on fb.FirebaseAuthMultiFactorException catch (e) {
      throw _secondFactor(e);
    } catch (e) {
      if (_appleCancelled(e)) throw const AuthException(AuthError.cancelled);
      throw AuthException(mapAuthException(e));
    }
  }

  @override
  Future<void> signOut() async {
    // Social logouts are best-effort: a provider that was never used (or whose
    // plugin is unavailable) must not fail the Firebase sign-out.
    Future<void> quiet(Future<void> Function() f) async {
      try {
        await f();
      } catch (_) {}
    }

    await Future.wait([
      _auth.signOut(),
      if (_googleReady) quiet(_google.signOut),
      quiet(_facebook.logOut),
    ]);
  }

  @override
  ReauthMethod? get reauthMethod {
    final u = _auth.currentUser;
    if (u == null) return null;
    final ids = {for (final p in u.providerData) p.providerId};
    if (ids.contains('password')) return ReauthMethod.password;
    if (ids.contains('google.com')) return ReauthMethod.google;
    if (ids.contains('facebook.com')) return ReauthMethod.facebook;
    if (ids.contains('apple.com')) return ReauthMethod.apple;
    return ReauthMethod.password;
  }

  @override
  Future<void> reauthenticate({String? password}) async {
    final user = _auth.currentUser;
    if (user != null && reauthMethod == ReauthMethod.apple) {
      return _reauthenticateWithApple(user);
    }
    final method = reauthMethod;
    if (user == null || method == null) {
      throw const AuthException(AuthError.unknown);
    }
    final fb.AuthCredential cred;
    switch (method) {
      case ReauthMethod.password:
        final email = user.email;
        if (email == null || password == null || password.isEmpty) {
          throw const AuthException(AuthError.wrongPassword);
        }
        cred = fb.EmailAuthProvider.credential(
          email: email,
          password: password,
        );
      case ReauthMethod.google:
        cred = await _googleCredential();
      case ReauthMethod.facebook:
        cred = await _facebookCredential();
      case ReauthMethod.apple:
        // Handled above: Apple has no credential to build up front.
        throw const AuthException(AuthError.unknown);
    }
    try {
      await user.reauthenticateWithCredential(cred);
      // A fresh token carries the new auth_time the callable checks.
      await user.getIdToken(true);
    } on fb.FirebaseAuthMultiFactorException catch (e) {
      throw _secondFactor(
        e,
        afterResolved: (c) async {
          await c.user?.getIdToken(true);
        },
      );
    } catch (e) {
      throw AuthException(mapAuthException(e));
    }
  }

  Future<void> _reauthenticateWithApple(fb.User user) async {
    try {
      await user.reauthenticateWithProvider(_appleProvider());
      await user.getIdToken(true);
    } on fb.FirebaseAuthMultiFactorException catch (e) {
      throw _secondFactor(
        e,
        afterResolved: (c) async {
          await c.user?.getIdToken(true);
        },
      );
    } catch (e) {
      if (_appleCancelled(e)) throw const AuthException(AuthError.cancelled);
      throw AuthException(mapAuthException(e));
    }
  }

  // Claims travel with the ID token: a role granted or removed after sign-in
  // shows up only when the token refreshes (about hourly, or on the next
  // sign-in), not instantly.
  @override
  Future<StaffRole?> staffRole() async {
    try {
      final result = await _auth.currentUser?.getIdTokenResult();
      return StaffRole.fromClaim(result?.claims?['staffRole']);
    } catch (_) {
      return null;
    }
  }
}

class _TotpChallenge implements SecondFactorChallenge {
  _TotpChallenge({
    required this.resolver,
    required this.enrollmentId,
    required this.assertion,
    required this.map,
    this.afterResolved,
  });

  final fb.MultiFactorResolver resolver;
  final String enrollmentId;
  final TotpAssertionFactory assertion;
  final AuthUser Function(fb.User) map;
  final Future<void> Function(fb.UserCredential)? afterResolved;

  @override
  Future<AuthUser> verify(String code) async {
    try {
      final a = await assertion(enrollmentId, code);
      final credential = await resolver.resolveSignIn(a);
      await afterResolved?.call(credential);
      return map(credential.user!);
    } catch (e) {
      throw AuthException(mapAuthException(e));
    }
  }
}

/// In-memory implementation for tests and widget previews.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.cancelSocial = false,
    this.emitBeforeName = false,
    AuthUser? initialUser,
    this.initialReauthMethod,
  }) : _current = initialUser;

  /// Overrides the method guessed from the user (for users set via
  /// [initialUser]).
  final ReauthMethod? initialReauthMethod;

  /// How many times [reauthenticate] succeeded.
  int reauthentications = 0;

  /// Non-null: sign-in and [reauthenticate] throw [SecondFactorRequired] and
  /// the challenge accepts only this code.
  String? totpCode;

  /// The role [staffRole] answers while signed in.
  StaffRole? staff;
  final bool cancelSocial;

  /// Mimics Firebase: authStateChanges fires before updateDisplayName lands.
  final bool emitBeforeName;
  final _users = <String, ({String password, AuthUser user})>{};
  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _current;
  int _seq = 0;

  void _emit(AuthUser? u) {
    _current = u;
    _controller.add(u);
  }

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => _current;

  @override
  Future<AuthUser> signInWithEmail(String email, String password) async {
    final rec = _users[email];
    if (rec == null) throw const AuthException(AuthError.userNotFound);
    if (rec.password != password) {
      throw const AuthException(AuthError.wrongPassword);
    }
    final code = totpCode;
    if (code != null) {
      throw SecondFactorRequired(
        _FakeChallenge(code, () => _emit(rec.user), rec.user),
      );
    }
    _emit(rec.user);
    return rec.user;
  }

  @override
  Future<AuthUser> registerWithEmail(
    String email,
    String password,
    String displayName,
  ) async {
    if (_users.containsKey(email)) {
      throw const AuthException(AuthError.emailInUse);
    }
    if (password.length < 8) throw const AuthException(AuthError.weakPassword);
    final user = AuthUser(
      uid: 'fake-${++_seq}',
      email: email,
      displayName: displayName,
    );
    _users[email] = (password: password, user: user);
    _emit(
      emitBeforeName
          ? AuthUser(uid: user.uid, email: email, displayName: null)
          : user,
    );
    return user;
  }

  Future<AuthUser> _social(String provider) async {
    if (cancelSocial) throw const AuthException(AuthError.cancelled);
    final user = AuthUser(
      uid: '$provider-${++_seq}',
      email: '$provider@example.com',
      displayName: 'Người dùng $provider',
    );
    final code = totpCode;
    if (code != null) {
      throw SecondFactorRequired(_FakeChallenge(code, () => _emit(user), user));
    }
    _emit(user);
    return user;
  }

  @override
  Future<AuthUser> signInWithGoogle() => _social('google');

  @override
  Future<AuthUser> signInWithFacebook() => _social('facebook');

  @override
  Future<AuthUser> signInWithApple() => _social('apple');

  @override
  Future<void> signOut() async => _emit(null);

  @override
  ReauthMethod? get reauthMethod {
    final u = _current;
    if (u == null) return null;
    if (initialReauthMethod != null) return initialReauthMethod;
    if (u.uid.startsWith('google-')) return ReauthMethod.google;
    if (u.uid.startsWith('facebook-')) return ReauthMethod.facebook;
    if (u.uid.startsWith('apple-')) return ReauthMethod.apple;
    return ReauthMethod.password;
  }

  @override
  Future<void> reauthenticate({String? password}) async {
    final u = _current;
    final method = reauthMethod;
    if (u == null || method == null) {
      throw const AuthException(AuthError.unknown);
    }
    if (method == ReauthMethod.password) {
      final rec = _users[u.email];
      if (password == null || rec == null || rec.password != password) {
        throw const AuthException(AuthError.wrongPassword);
      }
    } else if (cancelSocial) {
      throw const AuthException(AuthError.cancelled);
    }
    final code = totpCode;
    if (code != null) {
      throw SecondFactorRequired(
        _FakeChallenge(code, () => reauthentications++, u),
      );
    }
    reauthentications++;
  }

  @override
  Future<StaffRole?> staffRole() async => _current == null ? null : staff;
}

class _FakeChallenge implements SecondFactorChallenge {
  _FakeChallenge(this._code, this._done, this._user);
  final String _code;
  final void Function() _done;
  final AuthUser _user;

  @override
  Future<AuthUser> verify(String code) async {
    if (code != _code) throw const AuthException(AuthError.invalidCode);
    _done();
    return _user;
  }
}
