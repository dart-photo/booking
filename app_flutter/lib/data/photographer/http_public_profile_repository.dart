// lib/data/photographer/http_public_profile_repository.dart
import 'package:photobooking/data/content/content_repositories.dart';
import 'package:photobooking/data/content/http_photographer_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/photographer/photographer_intro.dart';
import 'package:photobooking/data/photographer/public_profile.dart';

/// `PublicProfileRepository` over `getPhotographerProfile`: the intro comes
/// from the profile; the card part (cover, specialties, area, next free day)
/// from the discovery summary when it has one, else from the profile itself.
class HttpPublicProfileRepository implements PublicProfileRepository {
  HttpPublicProfileRepository(this._api, {required this.photographers});
  final ApiClient _api;
  final PhotographerRepository photographers;

  @override
  Future<PhotographerProfile?> load(String uid) async {
    final Object? json;
    try {
      json = await _api.get(ApiPaths.photographer(uid));
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
    if (json is! Map<String, dynamic>) {
      throw const ApiException(200, ApiException.malformed);
    }
    final card = (await photographers.summaries([uid]))[uid];
    final summary =
        card ??
        photographerSummaryFromJson({
          ...json,
          'startingPriceVnd': json['startingPrice'],
          'responseMinutes': json['responseMinutesMedian'],
          'areaLabel': json['studioDistrict'] ?? json['serviceCity'],
        });
    if (summary == null) {
      throw const ApiException(200, ApiException.malformed);
    }
    final serviceCode = json['serviceAreaCode'];
    final studioCode = json['studioAreaCode'];
    return PhotographerProfile(
      summary: summary,
      intro: introFromMap(json),
      serviceAreaCode: serviceCode is String ? serviceCode : null,
      studioAreaCode: studioCode is String ? studioCode : null,
      needsAreaConfirmation: json['needsAreaConfirmation'] == true,
    );
  }
}
