// test/support/fake_consent_repository.dart
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/spot_walks/consent_repository.dart';

/// Records the decisions sent; the server is unreachable while [offline].
class FakeConsentRepository implements ConsentRepository {
  bool offline = false;

  /// Runs while a decision is on its way.
  Future<void> Function()? during;

  int attempts = 0;
  final puts = <({bool granted, String version, DateTime decidedAt})>[];

  @override
  Future<void> put({
    required bool granted,
    required String version,
    required DateTime decidedAt,
  }) async {
    attempts++;
    await during?.call();
    if (offline) throw const ApiException(0, ApiException.network);
    puts.add((granted: granted, version: version, decidedAt: decidedAt));
  }
}
