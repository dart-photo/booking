import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/l10n_ext.dart';
import 'package:photobooking/core/theme/app_icons.dart';
import 'package:photobooking/core/widgets/suggest_field.dart';
import 'package:photobooking/data/location/place_repository.dart';

/// Place field (be#66): before the first keystroke it lists the hot places
/// of [areaCode] (the places the user picked before come first, tagged), then
/// the places matching what is typed. Picking one reports it and tells the
/// server it is a recent pick.
///
/// Without [allowFreeText] the value is a [PlaceSuggestion] or null and the
/// field is invalid while text is typed but nothing is picked. A screen whose
/// place can be any address (a booking at the client's home) sets
/// [allowFreeText]: the text is then reported through [onText] as well.
class PlaceSuggestField extends StatelessWidget {
  const PlaceSuggestField({
    super.key,
    required this.repository,
    required this.onChanged,
    required this.label,
    this.areaCode,
    this.fieldKey,
    this.initialText,
    this.hint,
    this.enabled = true,
    this.allowFreeText = false,
    this.onText,
    this.onPendingChanged,
    this.forceError = false,
    this.maxLength,
    this.autofocus = false,
    this.textInputAction,
  });

  final PlaceRepository repository;
  final ValueChanged<PlaceSuggestion?> onChanged;
  final String label;

  /// The area whose hot places show before typing; null searches everywhere.
  final String? areaCode;
  final Key? fieldKey;
  final String? initialText;
  final String? hint;
  final bool enabled;
  final bool allowFreeText;
  final ValueChanged<String>? onText;
  final ValueChanged<bool>? onPendingChanged;
  final bool forceError;
  final int? maxLength;
  final bool autofocus;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SuggestField<PlaceSuggestion>(
      fieldKey: fieldKey,
      label: label,
      hint: hint,
      initialText: initialText,
      enabled: enabled,
      minChars: 0,
      scope: areaCode,
      prefixIcon: AppIcons.place,
      allowFreeText: allowFreeText,
      forceError: forceError,
      maxLength: maxLength,
      autofocus: autofocus,
      textInputAction: textInputAction,
      fetch: (q) async {
        final items = await repository.suggest(q: q, areaCode: areaCode);
        // Recent picks first, the server order otherwise (stable).
        return [
          ...items.where((p) => p.recent),
          ...items.where((p) => !p.recent),
        ];
      },
      labelOf: (p) => p.name,
      subtitleOf: (p) => p.areaName,
      badgeOf: (p) => p.recent ? l.placeRecentTag : null,
      tileKeyOf: (p) => Key('suggest-${p.kind.wire}-${p.id}'),
      onText: onText,
      onPendingChanged: onPendingChanged,
      onSelected: (p) {
        if (p != null) {
          // Best effort: a failed note must not block the pick.
          repository.touchRecent(p.kind, p.id).catchError((Object _) {});
        }
        onChanged(p);
      },
    );
  }
}
