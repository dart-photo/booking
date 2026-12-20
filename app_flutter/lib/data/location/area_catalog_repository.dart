import 'package:photobooking/data/location/area.dart';

/// The area catalogue (be#66): provinces and the areas inside them, searched
/// by what the user types. A suggestion field never saves free text that
/// matches nothing: it offers what [suggest] returns.
abstract class AreaCatalogRepository {
  /// Areas matching [query] (folded Vietnamese: "can tho", "TP.HCM"), best
  /// first; fewer than 2 characters is empty. [parentCode] keeps one province.
  Future<List<AreaOption>> suggest(
    String query, {
    String? parentCode,
    int limit = 8,
  });

  /// The areas inside the province [parentCode].
  Future<List<AreaOption>> children(String parentCode);

  /// One area by code (a hidden one included, so old references still show);
  /// null when unknown.
  Future<AreaOption?> byCode(String code);

  /// The one area [text] names, or null when it names none or several.
  Future<AreaOption?> resolve(String text);
}
