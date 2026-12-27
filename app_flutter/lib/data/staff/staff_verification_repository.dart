// lib/data/staff/staff_verification_repository.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/staff/staff_feed.dart';
import 'package:photobooking/data/staff/staff_paths.dart';
import 'package:photobooking/data/staff/staff_verification.dart';

/// S23.04 on the phone: who waits. There is no way to ask for one person.
abstract interface class StaffVerificationRepository {
  Future<StaffPage<StaffVerification>> list(
    StaffVerificationTab tab, {
    String? after,
  });
  Future<StaffVerificationCounts> counts();
}

class HttpStaffVerificationRepository implements StaffVerificationRepository {
  const HttpStaffVerificationRepository(this._api);

  final ApiClient _api;

  @override
  Future<StaffPage<StaffVerification>> list(
    StaffVerificationTab tab, {
    String? after,
  }) async => StaffPage.fromJson(
    await _api.get(
      StaffPaths.verifications,
      query: {'tab': tab.code, 'after': ?after},
    ),
    StaffVerification.fromJson,
  );

  @override
  Future<StaffVerificationCounts> counts() async =>
      StaffVerificationCounts.fromJson(
        await _api.get(StaffPaths.verificationCounts),
      );
}

final staffVerificationRepositoryProvider =
    Provider<StaffVerificationRepository>(
      (ref) => HttpStaffVerificationRepository(ref.watch(apiClientProvider)),
    );
