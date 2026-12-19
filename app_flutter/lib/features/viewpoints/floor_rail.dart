// lib/features/viewpoints/floor_rail.dart
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';

/// S29.07 floors: the floor codes from the highest down, then "Tất cả".
/// [selected] is the chosen floor code, null while all floors show.
class FloorRail extends StatelessWidget {
  const FloorRail({
    super.key,
    required this.floors,
    required this.selected,
    required this.onFloor,
    required this.onAll,
  });

  final List<SpotFloor> floors;
  final String? selected;
  final ValueChanged<String> onFloor;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final sorted = [...floors]..sort((a, b) => b.heightM.compareTo(a.heightM));
    return Semantics(
      label: l.s2907_rail,
      container: true,
      child: DecoratedBox(
        key: const Key('vp-floor-rail'),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: Theme.of(context).colorScheme.outline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s1),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final f in sorted)
                _Item(
                  key: Key('floor-${f.code}'),
                  label: f.code,
                  on: f.code == selected,
                  onTap: () => onFloor(f.code),
                ),
              _Item(
                key: const Key('floor-all'),
                label: l.s2907_all,
                on: selected == null,
                small: true,
                onTap: onAll,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    super.key,
    required this.label,
    required this.on,
    required this.onTap,
    this.small = false,
  });

  final String label;
  final bool on;
  final bool small;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: on,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: on ? scheme.primary : null,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s2,
                  vertical: AppSpace.s1,
                ),
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: small ? 9.5 : null,
                    fontWeight: FontWeight.w700,
                    color: on ? scheme.onPrimary : scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
