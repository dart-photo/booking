// lib/data/money/money_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/config/app_config.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/money/http_normalisation_repository.dart';
import 'package:photobooking/data/money/monetization.dart';
import 'package:photobooking/data/money/normalisation.dart';
import 'package:photobooking/data/money/normalisation_repository.dart';

/// The launch pricing flags of `GET /v1/config`; launch values when the block
/// is missing or malformed.
final monetizationProvider = Provider<Monetization>(
  (_) => Monetization.fromConfig(AppConfig.current),
);

final normalisationRepositoryProvider = Provider<NormalisationRepository>(
  (ref) => HttpNormalisationRepository(
    ref.watch(apiClientProvider),
    channel: ref.watch(realtimeChannelProvider),
  ),
);

/// The signed-in user's free orders and checklist; null when signed out.
final myNormalisationProvider =
    StreamProvider.autoDispose<NormalisationStatus?>((ref) {
      final uid = ref.watch(authStateProvider).value?.uid;
      if (uid == null) return Stream.value(null);
      return ref.watch(normalisationRepositoryProvider).watchStatus(uid);
    });

/// Data staff entered for the signed-in user, newest first; empty when signed
/// out.
final myNormalisationProposalsProvider =
    StreamProvider.autoDispose<List<NormalisationProposal>>((ref) {
      final uid = ref.watch(authStateProvider).value?.uid;
      if (uid == null) return Stream.value(const []);
      return ref.watch(normalisationRepositoryProvider).watchProposals(uid);
    });
