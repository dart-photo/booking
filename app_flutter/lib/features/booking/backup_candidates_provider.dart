// lib/features/booking/backup_candidates_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/booking/booking_providers.dart';
import 'package:photobooking/data/booking/booking_repository.dart';

/// What S04.03 asks backups for (#430): the main package, the day and start,
/// and the point the server measures the 30 km from.
typedef BackupQuery = ({
  String photographerId,
  String serviceId,
  String day,
  String start,
  double lat,
  double lng,
});

/// The backup candidates of [BackupQuery] (`GET /v1/bookings/backup-candidates`),
/// most responsive first; read once per query.
final backupCandidatesProvider = FutureProvider.autoDispose
    .family<List<BackupCandidate>, BackupQuery>(
      (ref, q) => ref
          .watch(bookingRepositoryProvider)
          .backupCandidates(
            photographerId: q.photographerId,
            serviceId: q.serviceId,
            day: q.day,
            start: q.start,
            lat: q.lat,
            lng: q.lng,
          ),
    );
