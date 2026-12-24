// S13.09: the last stretch on foot. The customer and the photographer see
// each other among the spot's buildings, borders and paths, in 3D. Opened
// from S13.05 and S14.03 while the photographer is on the way or has arrived;
// the way there stays Google Maps' ("Chỉ đường").
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/contact/contact_providers.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/data/instant/instant_providers.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/map/meet.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/instant/meet_controller.dart';
import 'package:photobooking/features/instant_work/instant_copy.dart';
import 'package:photobooking/features/spots/spot_shape_scene.dart';
import 'package:photobooking/features/viewpoints/app_map.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// Whether the two people of [r] may look for each other now.
bool meetingOpen(InstantRequest? r) =>
    r != null &&
    (r.status == InstantStatus.enRoute || r.status == InstantStatus.arrived);

/// "Tìm nhau trên bản đồ 3D" on S13.05 and S14.03.
class MeetButton extends StatelessWidget {
  const MeetButton({super.key, required this.path});

  final String path;

  @override
  Widget build(BuildContext context) => AppButton.outline(
    context.l10n.meetOpen,
    key: const Key('meet-open'),
    size: AppButtonSize.small,
    onPressed: () => context.push(path),
  );
}

class MeetScreen extends ConsumerStatefulWidget {
  const MeetScreen({
    super.key,
    required this.requestId,
    required this.photographer,
  });

  final String requestId;

  /// The caller is the photographer (else the customer).
  final bool photographer;

  @override
  ConsumerState<MeetScreen> createState() => _MeetScreenState();
}

class _MeetScreenState extends ConsumerState<MeetScreen>
    with WidgetsBindingObserver {
  final _map = MapEngineController();
  bool _tilted = true;

  /// The camera framed both people once; after that it is the user's.
  bool _framed = false;

  /// Ages the positions on screen when no new one comes.
  late final Timer _age;

  MeetController get _controller =>
      ref.read(meetControllerProvider(widget.requestId).notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _age = Timer.periodic(const Duration(seconds: 10), (_) => setState(() {}));
    ref.listenManual(instantRequestProvider(widget.requestId), (_, next) {
      if (next.hasValue && !meetingOpen(next.value)) _leave();
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _age.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // `inactive` is a passing state (a system dialog, the app switcher).
    if (state == AppLifecycleState.inactive) return;
    _controller.setForeground(state == AppLifecycleState.resumed);
  }

  /// The shoot started or the request ended: back to its own screen.
  void _leave() => WidgetsBinding.instance
    ..addPostFrameCallback((_) {
      if (mounted) _back();
    })
    ..scheduleFrame();

  void _back() => context.canPop()
      ? context.pop()
      : context.go(
          widget.photographer
              ? '/work/instant/${widget.requestId}'
              : '/instant/${widget.requestId}',
        );

  void _frame(MeetPerson me, MeetPerson other) => unawaited(
    _map.fit(
      meetFrame(me.at, other.at),
      padding: const EdgeInsets.fromLTRB(48, 120, 48, 280),
    ),
  );

  Future<void> _directions(InstantRequest r) async {
    final failed = context.l10n.contactOpenError;
    final messenger = ScaffoldMessenger.of(context);
    if (!await openDirections(ref.read(externalLauncherProvider), r)) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  Widget build(BuildContext context) => ScreenCode(
    ScreenCodes.instantMeet,
    child: Scaffold(
      body: AsyncView<InstantRequest?>(
        value: ref.watch(instantRequestProvider(widget.requestId)),
        onRetry: () => ref.invalidate(instantRequestProvider(widget.requestId)),
        data: (context, r) =>
            meetingOpen(r) ? _content(context, r!) : const SizedBox.shrink(),
      ),
    ),
  );

  Widget _content(BuildContext context, InstantRequest r) {
    final l = context.l10n;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ui = ref.watch(meetControllerProvider(widget.requestId));
    final me = ui.me;
    final now = ref.watch(clockProvider)();
    final read = ref.watch(instantMeetProvider(widget.requestId)).value;
    final other = read != null && now.difference(read.seenAt) < kMeetExpires
        ? read
        : null;
    final name = widget.photographer
        ? r.customerName
        : (r.photographer?.name ?? '');
    final meet = MapPoint(lat: r.meetPoint.lat, lng: r.meetPoint.lng);
    // The buildings are a help: without them the map still works.
    final spotId = ref.watch(spotAtProvider(meet)).value;
    final spot = spotId == null
        ? null
        : ref.watch(spotViewpointsProvider(spotId)).value;
    final status = me == null || other == null
        ? null
        : meetStatus(me, other, now);
    if (!_framed && me != null && other != null) {
      _framed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _frame(me, other));
    }
    final shape = dark ? AppColorsDark.primary : AppColors.primary;
    return Stack(
      children: [
        Positioned.fill(
          child: AppMap(
            controller: _map,
            credit: MapCredit.base,
            attributionBottom: MediaQuery.paddingOf(context).bottom,
            initial: me != null && other != null
                ? meetFrame(me.at, other.at)
                : GeoBounds.around(meet, 100),
            scene: buildMeetScene(
              me: me,
              other: other,
              meetPoint: ScenePin(
                id: 'meet',
                at: meet,
                label: l.meetPoint,
                color: dark ? AppColorsDark.warning : AppColors.warning,
              ),
              meLabel: l.mapPinYou,
              otherLabel: name,
              meColor: AppColors.mapSelf,
              otherColor: dark ? AppColorsDark.success : AppColors.success,
              areas: spot == null
                  ? const []
                  : borderAreas(spotId!, spot.borders, shape),
              lines: spot == null
                  ? const []
                  : pathLines(spot.layout.paths, shape),
              blocks: spot == null
                  ? const []
                  : architectureBlocks(
                      spotId!,
                      spot.architecture,
                      dark ? AppColorsDark.brick : AppColors.brick,
                    ),
              tilted: _tilted,
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: AppSpace.s3,
          right: AppSpace.s3,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpace.s3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MapRoundButton(
                    key: const Key('meet-back'),
                    tooltip: l.back,
                    icon: AppIcons.back,
                    onPressed: _back,
                  ),
                  const Spacer(),
                  Column(
                    children: [
                      MapRoundButton(
                        key: const Key('meet-tilt'),
                        tooltip: l.s2907_tilt,
                        icon: AppIcons.threeDRotation,
                        selected: _tilted,
                        onPressed: () => setState(() => _tilted = !_tilted),
                      ),
                      const SizedBox(height: AppSpace.s2),
                      MapRoundButton(
                        key: const Key('meet-frame'),
                        tooltip: l.meetFrame,
                        icon: AppIcons.myLocation,
                        onPressed: () => _frame(
                          me ?? other ?? _still(meet),
                          other ?? me ?? _still(meet),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: AppSpace.s3,
          right: AppSpace.s3,
          bottom: AppSpace.s5,
          child: SafeArea(
            top: false,
            child: _Panel(
              name: name,
              ui: ui,
              shared: other != null,
              status: status,
              floors: spot?.layout.floors ?? const [],
              onShare: () => unawaited(_controller.share()),
              onStop: _controller.stop,
              onFloor: _controller.setFloor,
              onSettings: () => unawaited(_controller.openSettings()),
              onDirections: () => unawaited(_directions(r)),
            ),
          ),
        ),
      ],
    );
  }

  static MeetPerson _still(MapPoint at) => MeetPerson(
    at: at,
    accuracyM: 0,
    seenAt: DateTime.fromMillisecondsSinceEpoch(0),
  );
}

/// How far the other person is, in words; [status] null while either side is
/// not on the map ([shared]: the other one is).
({String title, String? detail}) meetText(
  AppLocalizations l, {
  required String name,
  required bool shared,
  required MeetStatus? status,
}) {
  if (status == null) {
    return shared
        ? (title: l.meetOtherShares(name), detail: l.meetNeedYou)
        : (title: l.meetOtherWaiting(name), detail: null);
  }
  final climb = status.climbM;
  final level = climb == null || climb == 0
      ? null
      : climb > 0
      ? l.meetAbove(name, climb.round())
      : l.meetBelow(name, -climb.round());
  final distance = l.meetDistance(
    name,
    instantDistanceText(l, status.distanceM),
  );
  return switch (status.range) {
    _ when status.stale => (title: distance, detail: l.meetStale),
    MeetRange.together => (title: l.meetTogether, detail: l.meetTogetherHint),
    _ => (title: distance, detail: level),
  };
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.name,
    required this.ui,
    required this.shared,
    required this.status,
    required this.floors,
    required this.onShare,
    required this.onStop,
    required this.onFloor,
    required this.onSettings,
    required this.onDirections,
  });

  final String name;
  final MeetUi ui;
  final bool shared;
  final MeetStatus? status;
  final List<SpotFloor> floors;
  final VoidCallback onShare;
  final VoidCallback onStop;
  final ValueChanged<SpotFloor> onFloor;
  final VoidCallback onSettings;
  final VoidCallback onDirections;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final text = meetText(l, name: name, shared: shared, status: status);
    final permission = ui.permission;
    final denied =
        permission != null && permission != LocationPermissionStatus.granted;
    final settings =
        permission == LocationPermissionStatus.deniedForever ||
        permission == LocationPermissionStatus.serviceOff;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.brightness == Brightness.dark
          ? AppColorsDark.foregroundSecondary
          : AppColors.foregroundSecondary,
    );
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: theme.colorScheme.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                text.title,
                key: const Key('meet-title'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (text.detail case final detail?)
              Text(detail, key: const Key('meet-detail')),
            if (status?.range == MeetRange.far) ...[
              const SizedBox(height: AppSpace.s2),
              AppButton.outline(
                l.jobDirections,
                key: const Key('meet-directions'),
                size: AppButtonSize.small,
                onPressed: onDirections,
              ),
            ],
            if (floors.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s2),
              Text(l.meetFloor, style: muted),
              const SizedBox(height: AppSpace.s1),
              Wrap(
                spacing: AppSpace.s1,
                runSpacing: AppSpace.s1,
                children: [
                  for (final f in floors)
                    AppChip(
                      key: Key('meet-floor-${f.code}'),
                      label: f.name,
                      selected: f == ui.floor,
                      onChanged: (_) => onFloor(f),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpace.s2),
            Text(
              denied ? l.meetLocationNeeded : l.meetPrivacy(name),
              style: muted,
            ),
            const SizedBox(height: AppSpace.s2),
            if (ui.sharing)
              AppButton.outline(
                l.meetStop,
                key: const Key('meet-stop'),
                onPressed: onStop,
              )
            else
              AppButton.primary(
                settings ? l.meetSettings : l.meetShare,
                key: const Key('meet-share'),
                onPressed: settings ? onSettings : onShare,
              ),
          ],
        ),
      ),
    );
  }
}
