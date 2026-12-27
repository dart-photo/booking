// lib/data/spot_walks/http_consent_repository.dart
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/spot_walks/consent_repository.dart';

/// `ConsentRepository` over the booking-be API (be#224).
class HttpConsentRepository implements ConsentRepository {
  const HttpConsentRepository(this._api);

  final ApiClient _api;

  @override
  Future<void> put({
    required bool granted,
    required String version,
    required DateTime decidedAt,
  }) async {
    await _api.put(
      ApiPaths.spotWalksConsent,
      spotWalksConsentBody(
        granted: granted,
        version: version,
        decidedAt: decidedAt,
      ),
    );
  }
}

/// The `PUT /v1/me/consents/spot-walks` body.
Map<String, Object?> spotWalksConsentBody({
  required bool granted,
  required String version,
  required DateTime decidedAt,
}) => {
  'granted': granted,
  'version': version,
  'decidedAt': decidedAt.toUtc().toIso8601String(),
};
