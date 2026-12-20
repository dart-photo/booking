import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/theme/app_icons.dart';
import 'package:photobooking/core/widgets/suggest_field.dart';
import 'package:photobooking/data/location/area.dart';
import 'package:photobooking/data/location/area_catalog_repository.dart';

/// Province or area field (be#66): suggestions come from the catalogue and
/// the form value is an [AreaOption] or null. Typed text that matches nothing
/// is never a value: the field stays invalid until a suggestion is picked.
class AreaSuggestField extends StatelessWidget {
  const AreaSuggestField({
    super.key,
    required this.repository,
    required this.onChanged,
    required this.label,
    this.fieldKey,
    this.initial,
    this.initialText,
    this.parentCode,
    this.enabled = true,
    this.onPendingChanged,
    this.forceError = false,
    this.autofillHints,
    this.prefixIcon = AppIcons.city,
    this.textInputAction,
  });

  final AreaCatalogRepository repository;

  /// The picked area, or null when the text is empty or not picked yet.
  final ValueChanged<AreaOption?> onChanged;
  final String label;
  final Key? fieldKey;
  final AreaOption? initial;

  /// Shown, unpicked, when there is no [initial] (an old city to confirm).
  final String? initialText;

  /// Keeps the suggestions inside one province.
  final String? parentCode;
  final bool enabled;
  final ValueChanged<bool>? onPendingChanged;
  final bool forceError;
  final Iterable<String>? autofillHints;
  final IconData? prefixIcon;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) => SuggestField<AreaOption>(
    fieldKey: fieldKey,
    label: label,
    initial: initial,
    initialText: initialText,
    enabled: enabled,
    scope: parentCode,
    prefixIcon: prefixIcon,
    autofillHints: autofillHints,
    textInputAction: textInputAction,
    forceError: forceError,
    fetch: (q) => repository.suggest(q, parentCode: parentCode),
    labelOf: (a) => a.name,
    tileKeyOf: (a) => Key('suggest-${a.id}'),
    onSelected: onChanged,
    onPendingChanged: onPendingChanged,
  );
}
