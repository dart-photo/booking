// lib/data/photographer/http_provider_repository.dart
import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/photographer/provider_repository.dart';

class HttpProviderRepository implements ProviderRepository {
  HttpProviderRepository({required this.api});

  final ApiClient api;

  @override
  Future<ProviderType> setType(ProviderChoice choice) async {
    try {
      final res = await api.put(ApiPaths.providerType, {'type': choice.name});
      final raw = res is Map ? res['providerType'] : null;
      return ProviderType.fromCode(raw ?? choice.name);
    } on ApiException catch (e) {
      throw ProviderError(e.code);
    }
  }

  @override
  Future<void> setStudioAddress(StudioAddressInput address) async {
    try {
      await api.put(ApiPaths.studioAddress, address.toJson());
    } on ApiException catch (e) {
      throw ProviderError(e.code);
    }
  }

  @override
  Future<StudioAddressInput?> myStudioAddress(String uid) async {
    try {
      final res = await api.get(ApiPaths.studioAddress);
      if (res is! Map) return null;
      final line = res['line'];
      final district = res['district'];
      final city = res['city'];
      if (line is! String || district is! String || city is! String) {
        return null;
      }
      final ward = res['ward'];
      final lat = res['lat'];
      final lng = res['lng'];
      final code = res['areaCode'];
      return StudioAddressInput(
        line: line,
        ward: ward is String ? ward : null,
        district: district,
        city: city,
        lat: lat is num ? lat.toDouble() : null,
        lng: lng is num ? lng.toDouble() : null,
        areaCode: code is String ? code : null,
      );
    } on ApiException catch (e) {
      if (e.code == 'not_found' || e.statusCode == 404) return null;
      throw ProviderError(e.code);
    }
  }

  void dispose() {}
}
