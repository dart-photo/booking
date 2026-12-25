// lib/features/viewpoints/internal/review_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/map_scene.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_rules.dart';
import 'package:photobooking/features/viewpoints/app_map.dart';
import 'package:photobooking/features/viewpoints/internal/internal_entry.dart';
import 'package:photobooking/features/viewpoints/internal/reject_sheet.dart';
import 'package:photobooking/features/viewpoints/internal/review_controller.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';

const _pagerHeight = 200.0;
const _miniMapHeight = 120.0;
const _miniMapFrameM = 80.0;

bool _needsStepUp(Object e) =>
    e is ApiException && (e.code == 'mfa_required' || e.status == 401);

/// S29.11 "Duyệt chỗ đứng": the admin walks the submitted viewpoints oldest
/// first (photos, sender, mini map, checks) and approves or rejects each one.
/// Admin only; the router guards it.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, this.startId});

  /// The viewpoint to start with; the rest follow oldest first.
  final String? startId;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  var _busy = false;

  ReviewController get _c =>
      ref.read(reviewControllerProvider(widget.startId).notifier);

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/internal/viewpoints');
    }
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// Runs a decision; a second factor that expired asks for it again.
  Future<void> _decide(
    Future<ReviewOutcome> Function() run,
    String done,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final outcome = await run();
      if (!mounted) return;
      final l = context.l10n;
      _toast(switch (outcome) {
        ReviewOutcome.blocked => l.s2911_needsOtherAdmin,
        ReviewOutcome.decidedElsewhere => l.s2911_decidedElsewhere,
        ReviewOutcome.done => done,
      });
    } on Object catch (e) {
      if (!mounted) return;
      if (_needsStepUp(e)) {
        await handleMfaRequired(context, ref);
      } else {
        _toast(errorMessage(e, context.l10n));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _approve(ReviewItem item) {
    final l = context.l10n;
    return _decide(() => _c.approve(item.vp.id), l.s2911_approved);
  }

  Future<void> _reject(ReviewItem item) async {
    final l = context.l10n;
    final reason = await showRejectSheet(
      context,
      viewpointName: staffVpLabel(item.vp),
      senderName: _senderName(item),
    );
    if (reason == null || !mounted) return;
    await _decide(() => _c.reject(item.vp.id, reason), l.s2911_rejected);
  }

  Future<void> _edit(ReviewItem item) async {
    await context.push('/internal/viewpoints/${item.vp.id}/edit?review=1');
    if (!mounted) return;
    try {
      await _c.reloadCurrent();
    } on Object {
      // The row on screen stays; the decision still reads the server.
    }
  }

  String _senderName(ReviewItem item) => item.sender?.name ?? item.vp.createdBy;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final provider = reviewControllerProvider(widget.startId);
    final value = ref.watch(provider);
    ref.listen(provider, (_, next) {
      final e = next.error;
      if (e != null && _needsStepUp(e)) {
        unawaited(
          handleMfaRequired(context, ref).then((ok) {
            if (ok && mounted) ref.invalidate(provider);
          }),
        );
      }
    });
    final c = ref.read(provider.notifier);
    return ScreenCode(
      ScreenCodes.viewpointReview,
      child: Scaffold(
        body: SafeArea(
          child: AsyncView<List<ReviewItem>>(
            value: value,
            onRetry: () => ref.invalidate(provider),
            data: (context, items) {
              final item = c.current;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Bar(
                    title: l.s2911_title,
                    counter: item == null || items.isEmpty
                        ? null
                        : l.s2911_counter(c.index + 1, items.length),
                    onBack: _back,
                  ),
                  Expanded(
                    child: item == null
                        ? EmptyState(title: l.s2911_done)
                        : _ItemView(
                            key: ValueKey(item.vp.id),
                            item: item,
                            senderName: _senderName(item),
                            busy: _busy,
                            hasNext: c.index + 1 < items.length,
                            onApprove: () => unawaited(_approve(item)),
                            onReject: () => unawaited(_reject(item)),
                            onEdit: () => unawaited(_edit(item)),
                            onNext: c.next,
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.title, required this.onBack, this.counter});

  final String title;
  final String? counter;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s2,
        vertical: AppSpace.s1,
      ),
      child: Row(
        children: [
          IconButton(
            key: const Key('review-back'),
            tooltip: l.s2909_back,
            onPressed: onBack,
            icon: const AppIcon(AppIcons.back),
          ),
          Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
          if (counter != null)
            Padding(
              padding: const EdgeInsets.only(right: AppSpace.s2),
              child: Text(
                counter!,
                key: const Key('review-counter'),
                style: theme.textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class _ItemView extends StatelessWidget {
  const _ItemView({
    super.key,
    required this.item,
    required this.senderName,
    required this.busy,
    required this.hasNext,
    required this.onApprove,
    required this.onReject,
    required this.onEdit,
    required this.onNext,
  });

  final ReviewItem item;
  final String senderName;
  final bool busy;
  final bool hasNext;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onEdit;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final vp = item.vp;
    final role = item.sender?.role == 'admin'
        ? l.s2911_roleAdmin
        : l.s2911_roleCreator;
    final sent = toVn(vp.updatedAt);
    final time =
        '${sent.hour.toString().padLeft(2, '0')}:'
        '${sent.minute.toString().padLeft(2, '0')}';
    final description = vp.description?.trim();
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s4,
              AppSpace.s1,
              AppSpace.s4,
              AppSpace.s4,
            ),
            children: [
              _PhotoPager(photos: vp.photos),
              const SizedBox(height: AppSpace.s3),
              Text(
                vp.name,
                key: const Key('review-name'),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                l.s2911_sender(senderName, role, time, item.spotName),
                key: const Key('review-sender'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpace.s3),
              _MiniMap(vp: vp),
              const SizedBox(height: AppSpace.s2),
              _Checks(item: item),
              if (item.duplicate != null) ...[
                const SizedBox(height: AppSpace.s2),
                _Warning(
                  l.s2911_duplicate(
                    item.duplicate!.name,
                    item.duplicate!.meters.round(),
                  ),
                ),
              ],
              if (description != null && description.isNotEmpty) ...[
                const SizedBox(height: AppSpace.s3),
                Text(description, style: theme.textTheme.bodyMedium),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s4,
            AppSpace.s2,
            AppSpace.s4,
            AppSpace.s3,
          ),
          child: item.blocked
              ? _BlockedFooter(hasNext: hasNext, onNext: onNext)
              : _Footer(
                  item: item,
                  busy: busy,
                  onApprove: onApprove,
                  onReject: onReject,
                  onEdit: onEdit,
                ),
        ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.item,
    required this.busy,
    required this.onApprove,
    required this.onReject,
    required this.onEdit,
  });

  final ReviewItem item;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ready = item.vp.photosReady;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: AppButton.outline(
                l.s2911_reject,
                key: const Key('review-reject'),
                onPressed: busy ? null : onReject,
              ),
            ),
            const SizedBox(width: AppSpace.s2),
            Expanded(
              flex: 2,
              child: AppButton.primary(
                ready ? l.s2911_approve : l.s2911_processing,
                key: const Key('review-approve'),
                loading: busy,
                onPressed: busy || !ready ? null : onApprove,
              ),
            ),
          ],
        ),
        if (!item.own)
          AppButton.text(
            l.s2911_editFirst,
            key: const Key('review-edit'),
            onPressed: busy ? null : onEdit,
          ),
      ],
    );
  }
}

class _BlockedFooter extends StatelessWidget {
  const _BlockedFooter({required this.hasNext, required this.onNext});

  final bool hasNext;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            l.s2911_needsOtherAdmin,
            key: const Key('review-needs-other-admin'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.warning,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (hasNext)
          AppButton.text(
            l.s2911_next,
            key: const Key('review-next'),
            onPressed: onNext,
          ),
      ],
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      key: const Key('review-duplicate'),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s3),
        child: Row(
          children: [
            const AppIcon(AppIcons.warning, color: AppColors.warning),
            const SizedBox(width: AppSpace.s2),
            Expanded(child: Text(text, style: theme.textTheme.bodySmall)),
          ],
        ),
      ),
    );
  }
}

class _Checks extends StatelessWidget {
  const _Checks({required this.item});

  final ReviewItem item;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final ok = dark ? AppColorsDark.success : AppColors.success;
    final bad = dark ? AppColorsDark.error : AppColors.error;
    final vp = item.vp;
    final inRange = withinSpot(vp.point, item.spot);
    String? where;
    if (item.layout.floors.isNotEmpty) {
      final f = item.layout.floors.where((x) => x.code == vp.floorCode);
      final name = f.isEmpty ? vp.floorCode : f.first.name;
      if (name != null) where = l.s2911_floor(name);
    } else {
      final z = item.layout.zones.where((x) => x.id == vp.zoneId);
      if (z.isNotEmpty) where = l.s2911_zone(z.first.name);
    }
    final times = vp.bestTimes.map((t) => bestTimeLabel(l, t)).join(' · ');
    Widget chip(String text, {Color? color, Key? key}) => Text(
      text,
      key: key,
      style: theme.textTheme.labelMedium?.copyWith(
        color: color ?? theme.colorScheme.onSurface,
      ),
    );
    return Wrap(
      spacing: AppSpace.s3,
      runSpacing: AppSpace.s1,
      children: [
        chip(
          inRange ? l.s2911_inRange : l.s2911_outRange,
          color: inRange ? ok : bad,
          key: const Key('review-range'),
        ),
        ?(where == null ? null : chip(where)),
        chip(
          vp.elevationM == null
              ? l.s2911_noElevation
              : formatMeters(vp.elevationM!),
        ),
        chip(l.s2911_photoCount(vp.photos.length)),
        if (times.isNotEmpty) chip(times),
      ],
    );
  }
}

class _MiniMap extends StatelessWidget {
  const _MiniMap({required this.vp});

  final StaffViewpoint vp;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final accuracy = vp.accuracyM;
    final scene = MapScene(
      hillshade: false,
      pins: [
        ScenePin(
          id: vp.id,
          at: vp.point,
          label: staffVpLabel(vp),
          color: theme.colorScheme.primary,
          style: PinStyle.gps,
        ),
      ],
      circles: [
        if (accuracy != null && accuracy > 0)
          SceneCircle(
            center: vp.point,
            radiusM: accuracy,
            color: theme.colorScheme.primary,
          ),
      ],
    );
    return SizedBox(
      height: _miniMapHeight,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Stack(
          children: [
            AppMap(
              key: const Key('review-map'),
              scene: scene,
              initial: GeoBounds.around(vp.point, _miniMapFrameM),
              credit: MapCredit.short,
              interactive: false,
            ),
            if (accuracy != null)
              Positioned(
                top: AppSpace.s2,
                left: AppSpace.s2,
                child: DecoratedBox(
                  key: const Key('review-gps'),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s2,
                      vertical: AppSpace.s1,
                    ),
                    child: Text(
                      l.s2911_gps(accuracy.round()),
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PhotoPager extends StatefulWidget {
  const _PhotoPager({required this.photos});

  final List<StaffPhoto> photos;

  @override
  State<_PhotoPager> createState() => _PhotoPagerState();
}

class _PhotoPagerState extends State<_PhotoPager> {
  final _page = PageController();
  var _at = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _open(int start) {
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) =>
              _FullScreenPhotos(photos: widget.photos, start: start),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photos = widget.photos;
    return SizedBox(
      height: _pagerHeight,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Stack(
          children: [
            PageView.builder(
              key: const Key('review-photos'),
              controller: _page,
              itemCount: photos.length,
              onPageChanged: (i) => setState(() => _at = i),
              itemBuilder: (context, i) => _Photo(
                photo: photos[i],
                onTap: photos[i].url == null ? null : () => _open(i),
              ),
            ),
            if (photos.length > 1)
              Positioned(
                bottom: AppSpace.s2,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < photos.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == _at
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurface.withValues(
                                    alpha: 0.4,
                                  ),
                          ),
                          child: const SizedBox(width: 6, height: 6),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.photo, this.onTap});

  final StaffPhoto photo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final url = photo.url;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: url == null
          ? ColoredBox(
              color: theme.colorScheme.surfaceContainerHighest,
              child: Center(
                child: Text(
                  l.s2911_photoPending,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            )
          : NetworkPhoto(url: url),
    );
  }
}

class _FullScreenPhotos extends StatefulWidget {
  const _FullScreenPhotos({required this.photos, required this.start});

  final List<StaffPhoto> photos;
  final int start;

  @override
  State<_FullScreenPhotos> createState() => _FullScreenPhotosState();
}

class _FullScreenPhotosState extends State<_FullScreenPhotos> {
  late final List<StaffPhoto> _shown;
  late final PageController _controller;

  @override
  void initState() {
    super.initState();
    _shown = [
      for (final p in widget.photos)
        if (p.url != null) p,
    ];
    final first = widget.photos[widget.start].url;
    final initial = _shown.indexWhere((p) => p.url == first);
    _controller = PageController(initialPage: initial < 0 ? 0 : initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      key: const Key('review-fullscreen'),
      backgroundColor: AppColors.heroCanvas,
      body: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: _shown.length,
              itemBuilder: (context, i) => InteractiveViewer(
                child: NetworkPhoto(url: _shown[i].url!, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: AppSpace.s1,
              right: AppSpace.s1,
              child: IconButton(
                key: const Key('review-fullscreen-close'),
                tooltip: l.s2911_photoClose,
                onPressed: () => Navigator.of(context).pop(),
                icon: const AppIcon(AppIcons.close, color: AppColors.onScrim),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
