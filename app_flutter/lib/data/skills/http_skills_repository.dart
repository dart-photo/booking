// lib/data/skills/http_skills_repository.dart
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/skills/photographer_skills.dart';
import 'package:photobooking/data/skills/skills_repository.dart';
import 'package:photobooking/data/skills/skills_server_info.dart';

/// `SkillsRepository` over the booking-be API. The server scores the skills on
/// save (`completeness*`, `evidenceRemovedAt`); the client part is the only
/// thing sent. A photographer the API does not know loads as empty.
class HttpSkillsRepository implements SkillsRepository {
  HttpSkillsRepository(this._api);
  final ApiClient _api;

  @override
  Future<SkillsSnapshot> load(String uid) async {
    final Object? raw;
    try {
      raw = await _api.get(ApiPaths.photographerSkills(uid));
    } on ApiException catch (e) {
      if (e.code == 'not_found') {
        return const SkillsSnapshot(PhotographerSkills.empty);
      }
      rethrow;
    }
    return SkillsSnapshot(
      skillsFromMap(raw),
      skillsServerInfoFromMap(raw, _instant),
    );
  }

  @override
  Future<void> save(String uid, PhotographerSkills skills) async {
    await _api.put(ApiPaths.mySkills, skillsToMap(skills));
  }
}

DateTime? _instant(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toUtc() : null;
