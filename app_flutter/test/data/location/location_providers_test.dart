// test/data/location/location_providers_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/location/http_area_catalog_repository.dart';
import 'package:photobooking/data/location/http_place_repository.dart';
import 'package:photobooking/features/explore/location_controller.dart';

import '../http/mock_api.dart';

void main() {
  test('the catalogue and place providers are the HTTP adapters', () {
    final container = ProviderContainer(
      overrides: [apiClientProvider.overrideWithValue(MockApi().api())],
    );
    addTearDown(container.dispose);
    expect(
      container.read(areaCatalogRepositoryProvider),
      isA<HttpAreaCatalogRepository>(),
    );
    expect(
      container.read(placeRepositoryProvider),
      isA<HttpPlaceRepository>(),
    );
  });
}
