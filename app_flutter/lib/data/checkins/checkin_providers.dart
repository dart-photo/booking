// lib/data/checkins/checkin_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/checkins/checkin_repository.dart';
import 'package:photobooking/data/checkins/http_checkin_repository.dart';
import 'package:photobooking/data/http/api_providers.dart';

/// Check-ins live with the spots and posts on the API (be#64).
final checkinRepositoryProvider = Provider<CheckinRepository>(
  (ref) => HttpCheckinRepository(ref.watch(apiClientProvider)),
);

/// Whether check-ins exist at all: always, the API is the only backend. Tests
/// switch it off to hide the entry points (S09.01 row, S29.01 map segment).
final checkinsAvailableProvider = Provider<bool>((ref) => true);
