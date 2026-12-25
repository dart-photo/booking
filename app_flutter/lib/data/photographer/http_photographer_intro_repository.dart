// lib/data/photographer/http_photographer_intro_repository.dart
import 'dart:async';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/refetch_stream.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/photographer/photographer_intro.dart';

/// `PhotographerIntroRepository` over the API: the intro is read from the
/// public profile (`getPhotographerProfile`) and written with
/// `savePhotographerIntro`. [watch] reads again after each [save] of this
/// repository (the API announces no topic for the profile).
class HttpPhotographerIntroRepository implements PhotographerIntroRepository {
  HttpPhotographerIntroRepository(this._api);
  final ApiClient _api;

  final _saved = StreamController<String>.broadcast();

  @override
  Future<PhotographerIntro?> get(String uid) async {
    try {
      final json = await _api.get(ApiPaths.photographer(uid));
      return json is Map<String, dynamic> ? introFromMap(json) : null;
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  }

  @override
  Stream<PhotographerIntro?> watch(String uid) =>
      refetchOn(() => get(uid), _saved.stream.where((u) => u == uid));

  @override
  Future<void> save(
    String uid, {
    required String bio,
    required List<String> equipment,
  }) async {
    await _api.put(
      ApiPaths.myIntro,
      introToMap(bio: bio, equipment: equipment),
    );
    _saved.add(uid);
  }
}
