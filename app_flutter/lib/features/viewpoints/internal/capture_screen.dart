// lib/features/viewpoints/internal/capture_screen.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/map/map_providers.dart';
import 'package:photobooking/data/sensors/compass.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_rules.dart';
import 'package:photobooking/features/explore/location_controller.dart';
import 'package:photobooking/features/viewpoints/app_map.dart';
import 'package:photobooking/features/viewpoints/internal/capture_controller.dart';
import 'package:photobooking/features/viewpoints/internal/capture_form.dart';
import 'package:photobooking/features/viewpoints/internal/internal_entry.dart';
import 'package:photobooking/features/viewpoints/internal/internal_map_layer.dart'
    show packMarginM;
import 'package:photobooking/features/viewpoints/internal/spot_picker_step.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';

/// The map of S29.09 is this high in the mock.
const _mapHeight = 228.0;

/// How far the user must move the map (metres) before the centre pin counts
/// as dragged; the camera we move ourselves to a new GPS fix lands within it.
const _dragSlackM = 2.0;

/// The map is framed this wide (metres) around the viewpoint at first.
const _frameM = 60.0;

const _gpsZoom = 18.0;

/// S29.09 "Thêm chỗ đứng" / "Sửa chỗ đứng": position (GPS fix or dragged
/// pin), shooting direction (compass), 1 to 6 photos, then the form
/// (S29.09-more). Staff only; the router guards it.
class CaptureScreen extends ConsumerStatefulWidget {
  const CaptureScreen({super.key, required this.args});

  final CaptureArgs args;

  @override
  ConsumerState<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends ConsumerState<CaptureScreen>
    with WidgetsBindingObserver {
  final _handle = MapEngineController();
  StreamSubscription<LocationFix>? _fixes;
  StreamSubscription<int?>? _headings;
  var _framed = false;

  /// The OS still gives only approximate positions after we asked.
  var _reduced = false;

  /// The OS full-accuracy grant is asked once per stay in front of the user:
  /// again only after the app went to the background (the temporary grant
  /// ends there), never for the resume that the OS alert itself causes.
  var _needsPreciseAsk = true;
  var _listening = false;

  /// Camera targets we moved to for a GPS fix whose idle has not come yet.
  final _ownMoves = <MapPoint>[];
  final _packed = <String>{};

  CaptureArgs get _args => widget.args;
  CaptureController get _c =>
      ref.read(captureControllerProvider(_args).notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_listen());
    Future.microtask(() {
      if (mounted) unawaited(_c.load());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_unlisten());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The sensors run only while the screen is in front of the user.
    if (state == AppLifecycleState.resumed) {
      unawaited(_listen());
    } else if (state == AppLifecycleState.paused) {
      _needsPreciseAsk = true;
      unawaited(_unlisten());
    }
  }

  Future<void> _listen() async {
    if (_fixes != null || _listening) return;
    _listening = true;
    try {
      await _startSensors();
    } finally {
      _listening = false;
    }
  }

  Future<void> _startSensors() async {
    final repo = ref.read(locationRepositoryProvider);
    var status = await repo.permissionStatus();
    if (status == LocationPermissionStatus.notAsked ||
        status == LocationPermissionStatus.denied) {
      try {
        status = await repo.request();
      } on Object {
        // A request already in progress: the stream below stays empty.
      }
    }
    if (!mounted || _fixes != null) return;
    if (status == LocationPermissionStatus.granted && _needsPreciseAsk) {
      _needsPreciseAsk = false;
      // iOS "Precise Location" off / Android "Approximate": ask once for a
      // full-accuracy grant, else the pin would never follow the GPS.
      final precise = await repo.ensurePreciseAccuracy();
      if (!mounted || _fixes != null) return;
      if (_reduced == precise) setState(() => _reduced = !precise);
    }
    _fixes = repo.watchFixes().listen(_c.onFix);
    _headings = ref.read(compassProvider).headings().listen(_c.onHeading);
  }

  Future<void> _unlisten() async {
    final f = _fixes, h = _headings;
    _fixes = null;
    _headings = null;
    await f?.cancel();
    await h?.cancel();
  }

  Future<void> _save(bool submit) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final outcome = await _c.save(submit: submit);
    if (!mounted) return;
    final s = ref.read(captureControllerProvider(_args));
    final String? toast = switch (outcome) {
      SaveOutcome.queued =>
        s.sentNow
            ? (submit ? l.s2909_sent : l.s2909_draftSaved)
            : l.s2909_queued,
      SaveOutcome.localOnly => l.s2909_savedLocal,
      SaveOutcome.updated => l.s2909_updated,
      SaveOutcome.blocked => null,
    };
    if (toast == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(toast)));
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/internal/viewpoints');
    }
  }

  void _onIdle(MapViewport v) {
    final s = ref.read(captureControllerProvider(_args));
    final p = s.point;
    final centre = v.bounds.center;
    // Without a usable fix the pin starts at the spot centre: moving the map
    // away from it places the pin (no GPS accuracy is sent).
    final from = p ?? s.spot?.center;
    // The idle that ends a camera move of ours (the GPS follow) is not a
    // drag, even when a newer fix has already moved the pin on.
    // Only that move and the older ones are settled; a newer move of ours
    // may still be on its way.
    final own = _ownMoves.lastIndexWhere(
      (t) => distanceM(centre, t) < _dragSlackM,
    );
    if (own >= 0) {
      _ownMoves.removeRange(0, own + 1);
      return;
    }
    if (from == null || distanceM(centre, from) < _dragSlackM) return;
    _ownMoves.clear();
    _c.dragPinTo(centre);
  }

  /// Moves the camera to a pin that follows the GPS (not to one the user
  /// placed).
  void _follow(MapPoint? before, CaptureState s) {
    final p = s.point;
    if (p == null || p == before || s.pinMoved || !_framed) return;
    if (_ownMoves.length >= 8) _ownMoves.removeAt(0);
    _ownMoves.add(p);
    _handle.moveTo(MapCamera(lat: p.lat, lng: p.lng, zoom: _gpsZoom));
  }

  Future<void> _addPhoto() async {
    final l = context.l10n;
    final pick = await showAppSheet<_PhotoSource>(
      context,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.all(AppSpace.s4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppOptionTile(
              key: const Key('photo-camera'),
              label: l.s2909_camera,
              icon: AppIcons.camera,
              selected: false,
              onTap: () => Navigator.of(sheet).pop(_PhotoSource.camera),
            ),
            const SizedBox(height: AppSpace.s2),
            AppOptionTile(
              key: const Key('photo-gallery'),
              label: l.s2909_gallery,
              icon: AppIcons.album,
              selected: false,
              onTap: () => Navigator.of(sheet).pop(_PhotoSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (pick == null || !mounted) return;
    switch (pick) {
      case _PhotoSource.camera:
        await _c.addFromCamera();
      case _PhotoSource.gallery:
        await _c.addFromGallery(
          ask: (m) => showConfirmSheet(
            context,
            title: l.s2909_exifAsk(m),
            confirmLabel: l.s2909_exifKeep,
            keepLabel: l.s2909_exifDrop,
            danger: false,
          ),
        );
    }
  }

  Future<void> _pickZone(CaptureState s) async {
    final l = context.l10n;
    final zones = s.layout?.zones ?? const <SpotZone>[];
    final picked = await showAppSheet<String?>(
      context,
      builder: (sheet) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(AppSpace.s4),
        children: [
          for (final z in zones)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s2),
              child: AppOptionTile(
                key: Key('zone-${z.id}'),
                label: z.name,
                selected: z.id == s.zoneId,
                onTap: () => Navigator.of(sheet).pop(z.id),
              ),
            ),
          AppOptionTile(
            key: const Key('zone-none'),
            label: l.s2907_noFloor,
            selected: s.zoneId == null,
            onTap: () => Navigator.of(sheet).pop(''),
          ),
        ],
      ),
    );
    if (picked == null) return;
    _c.setZone(picked.isEmpty ? null : picked);
  }

  Future<void> _pickFloor(CaptureState s) async {
    final l = context.l10n;
    final floors = s.layout?.floors ?? const <SpotFloor>[];
    final picked = await showAppSheet<String?>(
      context,
      builder: (sheet) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(AppSpace.s4),
        children: [
          for (final f in floors)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s2),
              child: AppOptionTile(
                key: Key('floor-${f.code}'),
                label: f.name,
                selected: f.code == s.floorCode,
                onTap: () => Navigator.of(sheet).pop(f.code),
              ),
            ),
          AppOptionTile(
            key: const Key('floor-none'),
            label: l.s2907_noFloor,
            selected: s.floorCode == null,
            onTap: () => Navigator.of(sheet).pop(''),
          ),
        ],
      ),
    );
    if (picked == null) return;
    _c.setFloor(picked.isEmpty ? null : picked);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = ref.watch(captureControllerProvider(_args));
    ref
      ..listen(captureControllerProvider(_args).select((x) => x.spot?.id), (
        _,
        id,
      ) {
        // The chosen spot's tiles are kept for offline use, once per spot.
        final spot = ref.read(captureControllerProvider(_args)).spot;
        if (id == null || spot == null || !_packed.add(id)) return;
        unawaited(
          ref
              .read(tilePackStoreProvider)
              .ensurePack(
                id,
                GeoBounds.around(spot.center, spot.radiusM + packMarginM),
              ),
        );
      })
      ..listen(captureControllerProvider(_args).select((x) => x.needsStepUp), (
        _,
        need,
      ) {
        if (!need) return;
        _c.clearStepUp();
        unawaited(
          handleMfaRequired(context, ref).then((ok) {
            if (ok && mounted) unawaited(_c.load());
          }),
        );
      })
      ..listen(captureControllerProvider(_args).select((x) => x.point), (
        before,
        _,
      ) {
        _follow(before, ref.read(captureControllerProvider(_args)));
      })
      ..listen(captureControllerProvider(_args).select((x) => x.photoProblem), (
        _,
        problem,
      ) {
        if (problem == null) return;
        _c.clearPhotoProblem();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                problem == PhotoProblem.full
                    ? l.s2909_errMaxPhotos
                    : l.s2909_photoFailed,
              ),
            ),
          );
      });
    final editing = _args.viewpointId != null;
    final pickingSpot = !editing && _args.spotId == null && s.spot == null;
    return ScreenCode(
      ScreenCodes.viewpointCapture,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Bar(
                title: editing ? l.s2909_editTitle : l.s2909_title,
                onBack: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/internal/viewpoints');
                  }
                },
              ),
              Expanded(
                child: pickingSpot
                    ? SpotPickerStep(
                        near: s.gps,
                        onPick: (h) => unawaited(
                          _c.selectSpot(
                            ViewpointSpotRef(
                              id: h.id,
                              name: h.name,
                              center: h.point,
                              radiusM: h.radiusM,
                            ),
                          ),
                        ),
                      )
                    : AsyncView<CaptureState>(
                        value: switch (s.load) {
                          CaptureLoad.loading => const AsyncLoading(),
                          CaptureLoad.failed => AsyncError(
                            StateError(l.s2909_loadFailed),
                            StackTrace.empty,
                          ),
                          CaptureLoad.ready => AsyncData(s),
                        },
                        onRetry: () => unawaited(_c.load()),
                        error: (context, _, _) => Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpace.s4),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(l.s2909_loadFailed),
                                const SizedBox(height: AppSpace.s3),
                                AppButton.outline(
                                  l.retry,
                                  onPressed: () => unawaited(_c.load()),
                                ),
                              ],
                            ),
                          ),
                        ),
                        data: (context, s) => _Body(
                          args: _args,
                          state: s,
                          reducedAccuracy: _reduced,
                          handle: _handle,
                          onFramed: () => _framed = true,
                          onIdle: _onIdle,
                          onAddPhoto: _addPhoto,
                          onPickZone: () => unawaited(_pickZone(s)),
                          onPickFloor: () => unawaited(_pickFloor(s)),
                          onSave: (submit) => unawaited(_save(submit)),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _PhotoSource { camera, gallery }

class _Bar extends StatelessWidget {
  const _Bar({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s2,
        vertical: AppSpace.s1,
      ),
      child: Row(
        children: [
          IconButton(
            key: const Key('capture-back'),
            tooltip: context.l10n.s2909_back,
            onPressed: onBack,
            icon: const AppIcon(AppIcons.back),
          ),
          Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
          DecoratedBox(
            key: const Key('capture-internal-badge'),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s3,
                vertical: AppSpace.s1,
              ),
              child: Text(
                context.l10n.s2907_internal,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s2),
        ],
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.args,
    required this.state,
    required this.reducedAccuracy,
    required this.handle,
    required this.onFramed,
    required this.onIdle,
    required this.onAddPhoto,
    required this.onPickZone,
    required this.onPickFloor,
    required this.onSave,
  });

  final CaptureArgs args;
  final CaptureState state;
  final bool reducedAccuracy;
  final MapEngineController handle;
  final VoidCallback onFramed;
  final ValueChanged<MapViewport> onIdle;
  final Future<void> Function() onAddPhoto;
  final VoidCallback onPickZone;
  final VoidCallback onPickFloor;
  final ValueChanged<bool> onSave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = state;
    final theme = Theme.of(context);
    final c = ref.read(captureControllerProvider(args).notifier);
    final spot = s.spot!;
    final point = s.point;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s4,
        AppSpace.s1,
        AppSpace.s4,
        AppSpace.s6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (s.locked)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s2),
              child: Text(
                l.s2909_locked,
                key: const Key('capture-locked'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          if (reducedAccuracy)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s2),
              child: Text(
                l.s2909_reducedAccuracy,
                key: const Key('capture-reduced'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          SizedBox(
            height: _mapHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: Stack(
                children: [
                  AppMap(
                    scene: _scene(context, s),
                    initial: GeoBounds.around(point ?? spot.center, _frameM),
                    credit: MapCredit.base,
                    controller: handle,
                    onCameraIdle: (v) {
                      onFramed();
                      onIdle(v);
                    },
                  ),
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: AppSpace.s6),
                      child: IgnorePointer(
                        child: AppIcon(AppIcons.place, size: AppSpace.s8),
                      ),
                    ),
                  ),
                  if (s.accuracyM != null && !s.pinMoved)
                    Positioned(
                      top: AppSpace.s2,
                      left: 0,
                      right: 0,
                      child: Center(child: _GpsChip(s.accuracyM!, s.quality)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s2),
          Wrap(
            spacing: AppSpace.s2,
            runSpacing: AppSpace.s1,
            children: [
              if (point != null)
                _Tag(
                  key: const Key('chip-range'),
                  text: withinSpot(point, spot)
                      ? l.s2909_inRange(spot.name)
                      : l.s2909_outRange(spot.name),
                  tone: withinSpot(point, spot) ? _Tone.ok : _Tone.bad,
                ),
              if (s.layout != null && s.layout!.floors.isNotEmpty)
                _Tag(
                  key: const Key('chip-zone'),
                  text: l.s2909_floor(s.floorCode ?? l.s2907_noFloor),
                  onTap: onPickFloor,
                )
              else if (s.layout != null && s.layout!.zones.isNotEmpty)
                _Tag(
                  key: const Key('chip-zone'),
                  text: l.s2909_zone(_zoneName(s) ?? l.s2907_noFloor),
                  onTap: onPickZone,
                ),
              if (s.elevationPreview != null)
                _Tag(
                  key: const Key('chip-elev'),
                  text: l.s2909_elev(formatMeters(s.elevationPreview!.round())),
                ),
              if (s.headingDeg != null)
                _Tag(
                  key: const Key('chip-heading'),
                  text: l.s2909_heading(
                    s.headingDeg!,
                    headingLabel(l, s.headingDeg!),
                  ),
                  onTap: c.recaptureHeading,
                ),
            ],
          ),
          if (s.issues.contains(DraftIssue.floorUnknown) ||
              s.issues.contains(DraftIssue.floorNotAllowed))
            _ErrorLine(l.s2909_errFloor),
          if (s.issues.contains(DraftIssue.zoneUnknown))
            _ErrorLine(l.s2909_errZone),
          if (s.duplicate != null) ...[
            const SizedBox(height: AppSpace.s2),
            _DuplicateNote(s.duplicate!.meters.round(), s.duplicate!.name),
          ],
          const SizedBox(height: AppSpace.s3),
          Row(
            children: [
              Text(l.s2909_photos, style: theme.textTheme.titleSmall),
              const Spacer(),
              Text(
                l.s2909_photoCount(s.photos.length),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s2),
          _PhotoGrid(
            photos: s.photos,
            canAdd:
                !args.asReviewer &&
                !s.locked &&
                s.photos.length < ViewpointLimits.photosMax,
            canRemove: !s.locked,
            onAdd: () => unawaited(onAddPhoto()),
            onRemove: c.removePhoto,
          ),
          if (s.attempted && s.issues.contains(DraftIssue.photosMin))
            _ErrorLine(l.s2909_errPhotos),
          if (s.issues.contains(DraftIssue.photosMax))
            _ErrorLine(l.s2909_errMaxPhotos),
          const SizedBox(height: AppSpace.s4),
          CaptureForm(args: args, onSave: onSave),
        ],
      ),
    );
  }

  String? _zoneName(CaptureState s) {
    for (final z in s.layout?.zones ?? const <SpotZone>[]) {
      if (z.id == s.zoneId) return z.name;
    }
    return null;
  }

  MapScene _scene(BuildContext context, CaptureState s) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final near = s.duplicate;
    return MapScene(
      hillshade: false,
      pins: [
        for (final a in s.approved)
          ScenePin(
            id: a.id,
            at: a.point,
            label: near != null && near.id == a.id
                ? l.s2909_existing(near.meters.round())
                : a.name,
            color: theme.colorScheme.tertiary,
          ),
        if (s.gps != null)
          ScenePin(
            id: 'gps',
            at: s.gps!,
            label: '',
            color: theme.colorScheme.primary,
            style: PinStyle.gps,
          ),
      ],
      circles: [
        if (s.gps != null && s.gpsAccuracyM != null)
          SceneCircle(
            center: s.gps!,
            radiusM: s.gpsAccuracyM!.toDouble(),
            color: theme.colorScheme.primary.withValues(alpha: 0.2),
          ),
      ],
    );
  }
}

enum _Tone { plain, ok, bad }

class _Tag extends StatelessWidget {
  const _Tag({
    super.key,
    required this.text,
    this.tone = _Tone.plain,
    this.onTap,
  });

  final String text;
  final _Tone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final color = switch (tone) {
      _Tone.ok => dark ? AppColorsDark.success : AppColors.success,
      _Tone.bad => dark ? AppColorsDark.error : AppColors.error,
      _Tone.plain => theme.colorScheme.onSurface,
    };
    final label = Text(
      text,
      style: theme.textTheme.labelMedium?.copyWith(color: color),
    );
    final child = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s2,
        vertical: AppSpace.s2,
      ),
      child: label,
    );
    if (onTap == null) return child;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: onTap,
      child: child,
    );
  }
}

class _GpsChip extends StatelessWidget {
  const _GpsChip(this.accuracyM, this.quality);

  final int accuracyM;
  final FixQuality quality;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final good = quality == FixQuality.good;
    final color = good
        ? (dark ? AppColorsDark.success : AppColors.success)
        : AppColors.warning;
    return DecoratedBox(
      key: const Key('chip-gps'),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s3,
          vertical: AppSpace.s1,
        ),
        child: Text(
          good ? l.s2909_gpsGood(accuracyM) : l.s2909_gpsWeak(accuracyM),
          style: theme.textTheme.labelMedium?.copyWith(color: color),
        ),
      ),
    );
  }
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s1),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: Theme.of(context).colorScheme.error),
    ),
  );
}

class _DuplicateNote extends StatelessWidget {
  const _DuplicateNote(this.meters, this.name);

  final int meters;
  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sentence = context.l10n.s2909_duplicate(meters, name);
    final at = sentence.indexOf(name);
    final base = theme.textTheme.bodySmall;
    return DecoratedBox(
      key: const Key('duplicate-note'),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s2h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppIcon(AppIcons.info, size: AppSpace.s4),
            const SizedBox(width: AppSpace.s2),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: base,
                  children: at < 0
                      ? [TextSpan(text: sentence)]
                      : [
                          TextSpan(text: sentence.substring(0, at)),
                          TextSpan(
                            text: name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(text: sentence.substring(at + name.length)),
                        ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoGrid extends StatelessWidget {
  const _PhotoGrid({
    required this.photos,
    required this.canAdd,
    required this.canRemove,
    required this.onAdd,
    required this.onRemove,
  });

  final List<CapturePhoto> photos;
  final bool canAdd;
  final bool canRemove;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final tiles = <Widget>[
      for (var i = 0; i < photos.length; i++)
        _PhotoTile(
          key: Key('photo-$i'),
          photo: photos[i],
          onRemove: canRemove ? () => onRemove(i) : null,
          removeKey: Key('remove-photo-$i'),
        ),
      if (canAdd)
        InkWell(
          key: const Key('add-photo'),
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onAdd,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppIcon(AppIcons.camera),
                  const SizedBox(height: AppSpace.s1),
                  Text(l.s2909_addPhoto, style: theme.textTheme.labelMedium),
                ],
              ),
            ),
          ),
        ),
    ];
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      mainAxisSpacing: AppSpace.s2,
      crossAxisSpacing: AppSpace.s2,
      children: tiles,
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    super.key,
    required this.photo,
    required this.onRemove,
    required this.removeKey,
  });

  final CapturePhoto photo;
  final VoidCallback? onRemove;
  final Key removeKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget placeholder() => ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: const Center(child: AppIcon(AppIcons.image)),
    );
    final Widget image = photo.localPath.isNotEmpty
        ? Image.file(
            File(photo.localPath),
            fit: BoxFit.cover,
            cacheWidth: 400,
            errorBuilder: (_, _, _) => placeholder(),
          )
        : photo.thumbUrl != null
        ? NetworkPhoto(url: photo.thumbUrl!)
        : placeholder();
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: image,
        ),
        if (onRemove != null)
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              key: removeKey,
              tooltip: context.l10n.s2909_removePhoto,
              onPressed: onRemove,
              icon: const AppIcon(AppIcons.close, size: AppSpace.s4),
            ),
          ),
      ],
    );
  }
}
