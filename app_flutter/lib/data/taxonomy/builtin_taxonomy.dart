import 'package:photobooking/data/config/app_config.dart';

/// One entry of a stable-code catalogue (`taxonomy/skills/items/{id}`).
class TaxonomyOption {
  const TaxonomyOption(this.id, this.labelVi);
  final String id;
  final String labelVi;

  @override
  bool operator ==(Object other) =>
      other is TaxonomyOption && other.id == id && other.labelVi == labelVi;

  @override
  int get hashCode => Object.hash(id, labelVi);
}

List<TaxonomyOption> _options(AppConfig c, String group) => List.unmodifiable(
  c.taxonomyGroup(group).map((o) => TaxonomyOption(o.id, o.labelVi)),
);

final _specialties = ConfigDerived((c) => _options(c, 'specialties'));
final _styles = ConfigDerived((c) => _options(c, 'styles'));
final _extras = ConfigDerived((c) => _options(c, 'extras'));
final _languages = ConfigDerived((c) => _options(c, 'languages'));
final _audiences = ConfigDerived((c) => _options(c, 'audiences'));

/// The specialty catalogue (data-model/domain-model.md §4) from the API config
/// (`GET /v1/config` `taxonomy`, be#65, rows of `taxonomy_items`); ids never
/// change. Every list may be empty.
List<TaxonomyOption> get kSpecialties => _specialties.value;

List<TaxonomyOption> get kStyles => _styles.value;

/// Extra skills (spec 3e.2 `extras`).
List<TaxonomyOption> get kExtras => _extras.value;

/// Languages a photographer works in, labelled in their own language.
List<TaxonomyOption> get kLanguages => _languages.value;

/// Suitable clients (spec 3e.2 `audiences`): matching signals, not
/// techniques. `couple` is also a specialty code; look items up by group.
List<TaxonomyOption> get kAudiences => _audiences.value;

String _label(List<TaxonomyOption> list, String id) {
  for (final o in list) {
    if (o.id == id) {
      return o.labelVi;
    }
  }
  return id;
}

String specialtyLabel(String id) => _label(kSpecialties, id);
String styleLabel(String id) => _label(kStyles, id);
String extraLabel(String id) => _label(kExtras, id);
String languageLabel(String id) => _label(kLanguages, id);
String audienceLabel(String id) => _label(kAudiences, id);
