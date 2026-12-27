// lib/features/viewpoints/nav/nav_panel.dart
import 'dart:math' as math;

import 'package:flutter/semantics.dart' show SemanticsService;
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/features/viewpoints/nav/live_map_controller.dart';
import 'package:photobooking/features/viewpoints/nav/nav_guide.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';

/// S29.07-nav, -nav-far and -arrived: the panel under the map while the user is
/// guided to [LiveMapState.target]: how far, which way, Google Maps and the
/// end of it.
class NavPanel extends StatefulWidget {
  const NavPanel({
    super.key,
    required this.state,
    required this.onMaps,
    required this.onStop,
    required this.onDone,
    this.onViewpoint,
  });

  /// Has a target.
  final LiveMapState state;
  final VoidCallback onMaps;
  final VoidCallback onStop;

  /// "Xong" after arriving.
  final VoidCallback onDone;

  /// "Xem chỗ đứng" after arriving; null when the target is the whole spot.
  final VoidCallback? onViewpoint;

  @override
  State<NavPanel> createState() => _NavPanelState();
}

class _NavPanelState extends State<NavPanel> {
  /// The distance last read out.
  double? _spokenM;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _speak();
  }

  @override
  void didUpdateWidget(NavPanel old) {
    super.didUpdateWidget(old);
    if (old.state.target?.at != widget.state.target?.at) _spokenM = null;
    _speak();
  }

  /// Tells a screen reader the distance every 100 m (every kilometre while the
  /// target is far), not at each new position.
  void _speak() {
    final s = widget.state;
    final guide = s.guide;
    if (guide == null || s.arrived) return;
    final m = guide.remainingM;
    final spoken = _spokenM;
    final step = m > kNavFarM ? 1000 : 100;
    if (spoken != null && (spoken - m).abs() < step) return;
    _spokenM = m;
    SemanticsService.sendAnnouncement(
      View.of(context),
      _spokenLine(guide),
      Directionality.of(context),
    );
  }

  String _spokenLine(NavGuide guide) {
    final l = context.l10n;
    final distance = navDistanceSpoken(l, guide.remainingM);
    return widget.state.coarse
        ? l.s2907_navLeft(distance)
        : l.s2907_navLeftToward(
            distance,
            headingLabel(l, guide.bearingDeg.round()).toLowerCase(),
          );
  }

  /// What stands under the target's name.
  String _detail(NavGuide? guide) {
    final l = context.l10n;
    final s = widget.state;
    if (guide == null) return l.s2907_navWaiting;
    if (s.stale) return l.meetStale;
    final how = guide.ahead.isEmpty ? l.s2907_navStraight : l.s2907_navPath;
    return s.coarse
        ? '${l.s2907_navCoarse} · ${l.s2907_navStraight}'
        : l.s2907_navToward(
            headingLabel(l, guide.bearingDeg.round()).toLowerCase(),
            how,
          );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final s = widget.state;
    final target = s.target!;
    final guide = s.guide;
    final far = !s.arrived && (guide?.remainingM ?? 0) > kNavFarM;
    return Material(
      key: const Key('nav-panel'),
      color: theme.colorScheme.surface,
      shape: Border(top: BorderSide(color: theme.colorScheme.outline)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (s.arrived)
                Semantics(
                  liveRegion: true,
                  child: _Line(
                    icon: const AppIcon(AppIcons.check),
                    success: true,
                    title: l.s2907_arrived(target.name),
                    detail: l.s2907_arrivedHint,
                  ),
                )
              else
                Semantics(
                  label: guide == null
                      ? null
                      : '${target.name}. ${_spokenLine(guide)}. '
                            '${_detail(guide)}',
                  excludeSemantics: guide != null,
                  child: _Line(
                    icon: guide == null || s.coarse
                        ? const AppIcon(AppIcons.myLocation)
                        // Relative to the way the phone points; from north
                        // while that is unknown.
                        : Transform.rotate(
                            key: const Key('nav-arrow'),
                            angle:
                                (guide.bearingDeg - (s.headingDeg ?? 0)) *
                                math.pi /
                                180,
                            child: const AppIcon(AppIcons.navigation),
                          ),
                    title: target.name,
                    detail: _detail(guide),
                    distance: guide == null
                        ? null
                        : navDistance(guide.remainingM),
                  ),
                ),
              if (far) ...[
                const SizedBox(height: AppSpace.s3),
                Text(l.s2907_navFar, style: theme.textTheme.bodyMedium),
              ],
              const SizedBox(height: AppSpace.s3),
              if (s.arrived)
                _Buttons([
                  if (widget.onViewpoint case final open?)
                    AppButton.outline(l.s2907_arrivedView, onPressed: open),
                  AppButton.primary(
                    l.s2907_arrivedDone,
                    onPressed: widget.onDone,
                  ),
                ])
              else if (far)
                _Buttons([
                  AppButton.outline(l.s2907_navStop, onPressed: widget.onStop),
                  AppButton.primary(l.s2902_dirMaps, onPressed: widget.onMaps),
                ])
              else
                _Buttons([
                  AppButton.outline(
                    l.s2907_navMaps,
                    icon: const AppIcon(AppIcons.map, size: 18),
                    onPressed: widget.onMaps,
                  ),
                  AppButton.outline(l.s2907_navStop, onPressed: widget.onStop),
                ]),
            ],
          ),
        ),
      ),
    );
  }
}

/// The icon, the name with a line under it, and the distance.
class _Line extends StatelessWidget {
  const _Line({
    required this.icon,
    required this.title,
    required this.detail,
    this.distance,
    this.success = false,
  });

  final Widget icon;
  final String title;
  final String detail;
  final String? distance;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final (Color ground, Color ink) = success
        ? (
            dark ? AppColorsDark.successSubtle : AppColors.successSubtle,
            dark ? AppColorsDark.success : AppColors.success,
          )
        : (
            dark ? AppColorsDark.primarySubtle : AppColors.primarySubtle,
            theme.colorScheme.primary,
          );
    return Row(
      children: [
        ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(color: ground, shape: BoxShape.circle),
            child: SizedBox.square(
              dimension: 44,
              child: Center(
                child: IconTheme.merge(
                  data: IconThemeData(color: ink, size: 24),
                  child: icon,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                detail,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: context.mutedForeground,
                ),
              ),
            ],
          ),
        ),
        if (distance case final distance?) ...[
          const SizedBox(width: AppSpace.s2),
          Text(
            distance,
            maxLines: 1,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ],
    );
  }
}

/// Side by side, or one under the other where the labels would not fit.
class _Buttons extends StatelessWidget {
  const _Buttons(this.buttons);

  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final roomy =
          box.maxWidth / MediaQuery.textScalerOf(context).scale(1) >= 280;
      return Flex(
        direction: roomy ? Axis.horizontal : Axis.vertical,
        mainAxisSize: roomy ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: roomy
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.stretch,
        children: [
          for (final (i, b) in buttons.indexed) ...[
            if (i > 0) const SizedBox.square(dimension: AppSpace.s2),
            if (roomy) Expanded(child: b) else b,
          ],
        ],
      );
    },
  );
}
