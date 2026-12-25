import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/verification/http_verification_repository.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/money/money_providers.dart';
import 'package:photobooking/data/photographer/photographer_setup_providers.dart';
import 'package:photobooking/data/user/user_contact_providers.dart';
import 'package:photobooking/data/verification/firebase_phone_verifier.dart';
import 'package:photobooking/data/verification/phone_verifier.dart';
import 'package:photobooking/data/verification/verification.dart';
import 'package:photobooking/data/verification/verification_repository.dart';

final verificationRepositoryProvider = Provider<VerificationRepository>(
  (ref) => HttpVerificationRepository(
    ref.watch(apiClientProvider),
    channel: ref.watch(realtimeChannelProvider),
  ),
);

final phoneVerifierProvider = Provider<PhoneVerifier>(
  (ref) => FirebasePhoneVerifier(),
);

/// A real identity vendor is wired (`--dart-define=REAL_IDENTITY=true`); while
/// false the app shows the fake VNeID / NFC sheets (Decision 6).
final identityModeRealProvider = Provider<bool>(
  (_) => const bool.fromEnvironment('REAL_IDENTITY'),
);

/// Whether the verification fee is a required step (Decision 24). Read from
/// the server's `monetization` flags (be#67): off at launch, on only while
/// `enabled` and `verificationFeeRequired` are both true.
final verificationFeeRequiredProvider = Provider<bool>(
  (ref) => ref.watch(monetizationProvider).feeRequired,
);

/// The signed-in provider's verification: `verifications/{uid}` read with the
/// contact's `phoneVerified` flag and the kind of the own provider type. A
/// missing document is `VerificationState.initial(kind)`.
final myVerificationProvider = StreamProvider.autoDispose<VerificationState>((
  ref,
) async* {
  // Every watch happens before the first await: a rebuild during an await
  // must not leave this run calling watch on a disposed ref.
  final feeRequired = ref.watch(verificationFeeRequiredProvider);
  final now = ref.watch(clockProvider);
  final repo = ref.watch(verificationRepositoryProvider);
  final userFuture = ref.watch(authStateProvider.future);
  final contactFuture = ref.watch(currentContactProvider.future);
  final introFuture = ref.watch(myIntroProvider.future);

  final user = await userFuture;
  if (user == null) {
    yield VerificationState.initial(
      VerificationKind.individual,
      feeRequired: feeRequired,
    );
    return;
  }
  final contact = await contactFuture;
  final intro = await introFuture;
  final kind = verificationKindOf(
    intro?.providerType ?? ProviderType.individual,
  );
  yield* repo
      .watchRaw(user.uid)
      .map(
        (d) => verificationFromFirestore(
          d,
          phoneVerified: contact?.phoneVerified ?? false,
          kind: kind,
          feeRequired: feeRequired,
          now: now(),
        ),
      );
});
