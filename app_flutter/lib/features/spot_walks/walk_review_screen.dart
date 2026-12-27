// lib/features/spot_walks/walk_review_screen.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/app/tabs.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/features/explore/area_picker_sheet.dart';
import 'package:photobooking/features/spot_walks/walk_copy.dart';
import 'package:photobooking/features/spot_walks/walk_delete_sheet.dart';
import 'package:photobooking/features/spot_walks/walk_map.dart';
import 'package:photobooking/features/spot_walks/walk_prompt_gate.dart';
import 'package:photobooking/features/spot_walks/walk_review_controller.dart';
import 'package:photobooking/features/spot_walks/walk_send.dart';
import 'package:photobooking/features/spot_walks/walk_trim_section.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// S29.15: the user looks at a walk the app kept, completes it and sends it.
/// A known spot (S29.15-fill) needs one tap; a new one a photo, a name and
/// the tick that the place is public.
class WalkReviewScreen extends ConsumerStatefulWidget {
  const WalkReviewScreen({super.key, required this.clientId});

  final String clientId;

  @override
  ConsumerState<WalkReviewScreen> createState() => _WalkReviewScreenState();
}

class _WalkReviewScreenState extends ConsumerState<WalkReviewScreen> {
  bool _sending = false;

  WalkReviewController get _controller =>
      ref.read(walkReviewProvider(widget.clientId).notifier);

  void _close() =>
      context.canPop() ? context.pop() : context.go(AppTab.home.path);

  Future<void> _send() async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      final item = await _controller.prepare();
      if (item == null || !mounted) return;
      if (!await sendWithPhone(context, ref, item)) return;
      if (mounted) _close();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _drop(WalkItem item) async {
    final gate = ref.read(walkPromptGateProvider);
    if (!await confirmDeleteWalk(context, ref, local: item)) return;
    await gate.skip(item);
    if (mounted) _close();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final value = ref.watch(walkReviewProvider(widget.clientId));
    final s = value.value;
    return ScreenCode(
      ScreenCodes.spotWalkReview,
      label: s == null || s.isNew ? null : 'fill',
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            key: const Key('walk-review-close'),
            tooltip: l.s2915_close,
            icon: const AppIcon(AppIcons.close),
            onPressed: _close,
          ),
          title: s == null
              ? null
              : Text(s.isNew ? l.s2915_titleNew : l.s2915_titleFill),
        ),
        body: AsyncView<WalkReviewState?>(
          value: value,
          onRetry: () => ref.invalidate(walkReviewProvider(widget.clientId)),
          isEmpty: (s) => s == null,
          empty: (_) => EmptyState(title: l.s2915_gone),
          data: (_, s) => _Form(state: s!, controller: _controller),
        ),
        bottomNavigationBar: s == null
            ? null
            : AppFooterBar(
                child: Row(
                  children: [
                    SizedBox(
                      width: 84,
                      child: AppButton.outline(
                        l.s2915_drop,
                        key: const Key('walk-drop'),
                        onPressed: _sending ? null : () => _drop(s.item),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s2),
                    Expanded(
                      child: AppButton.primary(
                        l.s2915_send,
                        key: const Key('walk-send'),
                        loading: _sending,
                        onPressed: s.canSend ? _send : null,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.state, required this.controller});

  final WalkReviewState state;
  final WalkReviewController controller;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  late final _name = TextEditingController(text: _s.item.name);
  late final _description = TextEditingController(text: _s.item.description);
  late bool _describing = (_s.item.description ?? '').isNotEmpty;
  final _fields = {for (final f in WalkField.values) f: GlobalKey()};

  WalkReviewState get _s => widget.state;
  WalkReviewController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    final blamed = walkErrorField(_s.item.lastError);
    if (blamed == null) return;
    if (blamed == WalkField.description) _describing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final field = _fields[blamed]!.currentContext;
      if (field == null) return;
      unawaited(Scrollable.ensureVisible(field, alignment: 0.3));
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  /// What the server said about [field].
  String? _refusal(WalkField field) {
    final error = _s.item.lastError;
    return error != null && walkErrorField(error) == field
        ? walkErrorText(context.l10n, error)
        : null;
  }

  Future<void> _pickPhoto() async {
    final l = context.l10n;
    final camera = await showAppSheet<bool>(
      context,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s4,
          0,
          AppSpace.s4,
          AppSpace.s4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton.outline(
              l.s2909_camera,
              key: const Key('walk-photo-camera'),
              icon: const AppIcon(AppIcons.camera, size: 18),
              onPressed: () => Navigator.of(sheet).pop(true),
            ),
            const SizedBox(height: AppSpace.s2),
            AppButton.outline(
              l.s2909_gallery,
              key: const Key('walk-photo-gallery'),
              icon: const AppIcon(AppIcons.album, size: 18),
              onPressed: () => Navigator.of(sheet).pop(false),
            ),
          ],
        ),
      ),
    );
    if (camera != null && mounted) await _c.pickPhoto(camera: camera);
  }

  Future<void> _pickArea() async {
    final area = await pickAreaOption(context);
    if (area != null && mounted) _c.setArea(area);
  }

  Widget _photo(String label) => _PhotoBox(
    file: _s.photoFile,
    busy: _s.photoBusy,
    label: label,
    onPick: _pickPhoto,
  );

  Widget _map(double height) => SizedBox(
    height: height,
    child: WalkMap(
      track: _s.track,
      headM: _s.item.trimHeadM,
      tailM: _s.item.trimTailM,
    ),
  );

  Widget _photoError() {
    final text = _s.photoFailed
        ? context.l10n.s2915_photoBad
        : _refusal(WalkField.photo);
    return text == null ? const SizedBox.shrink() : _ErrorLine(text);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final item = _s.item;
    final error = item.lastError;
    final spotId = item.targetSpotId;
    final spot = _s.isNew || spotId == null
        ? null
        : ref.watch(spotProvider(spotId)).value;
    // Somebody completed the spot meanwhile: there is no reward any more.
    final complete = spot != null && !spot.walkNeeded;
    final reward = complete
        ? null
        : walkRewardText(
            l,
            ref.watch(myFeeRewardsProvider(item.ownerUid)).value,
          );
    final trim = WalkTrimSection(
      totalM: _s.totalM,
      keptM: _s.kept.lengthM,
      headM: item.trimHeadM,
      tailM: item.trimTailM,
      tooShort: _s.tooShort,
      onHead: _c.trimHead,
      onTail: _c.trimTail,
    );
    const gap = SizedBox(height: AppSpace.s3);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null && walkErrorField(error) == null) ...[
            _ErrorLine(walkErrorText(l, error)),
            gap,
          ],
          ..._s.isNew
              ? _newSpot(l, trim, gap)
              : _fill(l, trim, gap, spot, complete),
          if (reward != null) ...[
            gap,
            _NoteLine(icon: AppIcons.ticket, text: reward),
          ],
          gap,
          _NoteLine(
            icon: AppIcons.lock,
            text: _s.isNew ? l.s2915_privacyNew : l.s2915_privacyFill,
          ),
          if (!_s.isNew) ...[
            gap,
            Text(
              l.s2915_publicBySending,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _newSpot(AppLocalizations l, Widget trim, Widget gap) {
    final item = _s.item;
    const height = 124.0;
    return [
      Row(
        children: [
          Expanded(child: _map(height)),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: SizedBox(
              key: _fields[WalkField.photo],
              height: height,
              child: _photo(l.s2915_photoAdd),
            ),
          ),
        ],
      ),
      _photoError(),
      trim,
      gap,
      TextField(
        key: _fields[WalkField.name],
        controller: _name,
        maxLength: walkNameMax,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        onChanged: _c.setName,
        decoration: InputDecoration(
          labelText: l.s2915_name,
          helperText: l.s2915_nameHint,
          helperMaxLines: 2,
          errorMaxLines: 3,
          errorText: _s.nameLeaks
              ? l.fieldErrContactLeak
              : _refusal(WalkField.name),
        ),
      ),
      gap,
      Semantics(
        button: true,
        child: InkWell(
          key: _fields[WalkField.area],
          onTap: _pickArea,
          child: InputDecorator(
            key: const Key('walk-area'),
            isEmpty: item.areaName == null,
            decoration: InputDecoration(
              labelText: item.areaName == null
                  ? l.s2915_areaPick
                  : _s.areaSuggested
                  ? l.s2915_areaSuggested
                  : l.s2915_area,
              errorMaxLines: 3,
              errorText: _refusal(WalkField.area),
              suffixIcon: const AppIcon(AppIcons.expandMore),
            ),
            child: Text(
              item.areaName ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
      if (_describing) ...[
        gap,
        TextField(
          key: _fields[WalkField.description],
          controller: _description,
          maxLength: walkDescriptionMax,
          minLines: 2,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          onChanged: _c.setDescription,
          decoration: InputDecoration(
            labelText: l.s2915_description,
            errorMaxLines: 3,
            errorText: _s.descriptionLeaks
                ? l.fieldErrContactLeak
                : _refusal(WalkField.description),
          ),
        ),
      ] else
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton.text(
            l.s2915_descriptionAdd,
            key: const Key('walk-describe'),
            icon: const AppIcon(AppIcons.add, size: 18),
            onPressed: () => setState(() => _describing = true),
          ),
        ),
      CheckboxListTile(
        key: const Key('walk-public'),
        value: _s.publicPlace,
        onChanged: (v) => _c.setPublicPlace(v ?? false),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        title: Text(
          l.s2915_public,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    ];
  }

  List<Widget> _fill(
    AppLocalizations l,
    Widget trim,
    Widget gap,
    Spot? spot,
    bool complete,
  ) {
    final item = _s.item;
    final needsPhoto = spot == null
        ? item.targetNeedsPhoto
        : spot.cover == null;
    String join(List<String> parts) => parts.length == 2
        ? l.s2915_partsAnd(parts.first, parts.last)
        : parts.single;
    final adds = [
      if (spot != null && !spot.hasPath)
        l.s2915_partPath(walkLength(_s.kept.lengthM)),
      if (spot != null && !spot.hasBorder) l.s2915_partBorder,
    ];
    final keeps = [
      if (spot != null && spot.hasPath) l.s2915_partPathKept,
      if (spot != null && spot.hasBorder) l.s2915_partBorder,
    ];
    return [
      _SpotCard(
        name: spot?.name ?? item.targetSpotName ?? '',
        city: spot?.city,
        coverUrl: spot?.cover?.cardUrl,
        kept: needsPhoto ? l.s2915_spotKeptNoPhoto : l.s2915_spotKept,
      ),
      gap,
      _map(196),
      if (complete) ...[
        gap,
        _NoteLine(icon: AppIcons.checkCircle, text: l.s2915_complete),
      ],
      if (adds.isNotEmpty || keeps.isNotEmpty) ...[
        gap,
        Wrap(
          spacing: AppSpace.s2,
          runSpacing: AppSpace.s2,
          children: [
            if (adds.isNotEmpty)
              _PartChip(l.s2915_adds(join(adds)), added: true),
            if (keeps.isNotEmpty)
              _PartChip(l.s2915_keeps(join(keeps)), added: false),
          ],
        ),
      ],
      // A photo already chosen stays in sight: it is sent too.
      if (needsPhoto || item.photo != null) ...[
        gap,
        SizedBox(
          key: _fields[WalkField.photo],
          height: 124,
          child: _photo(l.s2915_photoAddOptional),
        ),
        _photoError(),
      ],
      trim,
    ];
  }
}

/// The cover, or the box that asks for one.
class _PhotoBox extends StatelessWidget {
  const _PhotoBox({
    required this.file,
    required this.busy,
    required this.label,
    required this.onPick,
  });

  final File? file;
  final bool busy;
  final String label;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppRadius.xl);
    final photo = file;
    final Widget child;
    if (busy) {
      child = const Center(child: DotRingLoader(size: LoaderSize.inline));
    } else if (photo == null) {
      child = Semantics(
        button: true,
        child: InkWell(
          key: const Key('walk-photo-add'),
          onTap: onPick,
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppIcon(AppIcons.addPhoto),
                const SizedBox(height: AppSpace.s1),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      child = Stack(
        fit: StackFit.expand,
        children: [
          Image.file(
            photo,
            fit: BoxFit.cover,
            cacheWidth: 800,
            semanticLabel: l.s2915_photoLabel,
            errorBuilder: (_, _, _) =>
                const Center(child: AppIcon(AppIcons.brokenImage)),
          ),
          Positioned(
            right: AppSpace.s2,
            bottom: 0,
            child: AppButton.outline(
              l.s2915_photoChange,
              key: const Key('walk-photo-change'),
              size: AppButtonSize.xsmall,
              style: OutlinedButton.styleFrom(
                backgroundColor: theme.colorScheme.surface,
              ),
              onPressed: onPick,
            ),
          ),
        ],
      );
    }
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// The spot a walk completes (mock `.card`).
class _SpotCard extends StatelessWidget {
  const _SpotCard({
    required this.name,
    required this.city,
    required this.coverUrl,
    required this.kept,
  });

  final String name;
  final String? city;
  final String? coverUrl;
  final String kept;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final url = coverUrl;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: SizedBox.square(
            dimension: 56,
            child: ColoredBox(
              color: theme.colorScheme.surfaceContainerHighest,
              child: url == null
                  ? const Center(child: AppIcon(AppIcons.place))
                  : NetworkPhoto(url: url, retry: false),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: theme.textTheme.titleSmall),
              if (city case final city? when city.isNotEmpty)
                Text(city, style: theme.textTheme.bodySmall),
              Text(kept, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Sẽ thêm: …" or "Giữ nguyên: …"; the words carry the meaning, not the
/// colour.
class _PartChip extends StatelessWidget {
  const _PartChip(this.text, {required this.added});

  final String text;
  final bool added;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: added
            ? (dark ? AppColorsDark.successSubtle : AppColors.successSubtle)
            : theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s3,
          vertical: AppSpace.s1,
        ),
        child: Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            color: added
                ? (dark ? AppColorsDark.success : AppColors.success)
                : null,
          ),
        ),
      ),
    );
  }
}

class _NoteLine extends StatelessWidget {
  const _NoteLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppIcon(icon, size: 18),
      const SizedBox(width: AppSpace.s2),
      Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
    ],
  );
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpace.s1),
        child: Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
      ),
    );
  }
}
