import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/violations/http_violations_repository.dart';
import 'package:photobooking/data/violations/violation.dart';
import 'package:photobooking/data/violations/violations_repository.dart';

final violationsRepositoryProvider = Provider<ViolationsRepository>(
  (ref) => HttpViolationsRepository(
    api: ref.watch(apiClientProvider),
    currentUid: () => ref.watch(authStateProvider).value?.uid ?? '',
  ),
);

/// The signed-in user's violations and penalties; refreshes on the realtime
/// topic `user:<uid>:violations`.
final myViolationsProvider = StreamProvider<MyViolations>(
  (ref) => ref.watch(violationsRepositoryProvider).watch(),
);

/// When the user may upload photos again, or null when they may now (S10.01
/// "Đang bị khoá tải ảnh"). Errors and loading read as not suspended: the
/// server still refuses with `upload_suspended`.
final uploadSuspendedUntilProvider = Provider<DateTime?>((ref) {
  final v = ref.watch(myViolationsProvider).value;
  return v?.penalties.uploadSuspendedAt(ref.watch(clockProvider)());
});
