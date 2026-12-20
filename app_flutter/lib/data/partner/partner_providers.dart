// lib/data/partner/partner_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/partner/http_partner_repository.dart';
import 'package:photobooking/data/partner/partner_repository.dart';

final partnerRepositoryProvider = Provider<PartnerRepository>(
  (ref) => HttpPartnerRepository(
    ref.watch(apiClientProvider),
    uid: ref.watch(authStateProvider).value?.uid,
    channel: ref.watch(realtimeChannelProvider),
  ),
);
