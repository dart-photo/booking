// lib/features/staff/widgets/ephemeral_image.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/data/staff/staff_file_repository.dart';

/// A private image (dispute evidence, award proof): downloaded into memory
/// only, never through the disk cache of `NetworkPhoto`, and dropped from
/// memory when it leaves the screen. Give it a bounded width.
///
/// The server logs every link, so it asks for one when it appears and again
/// only when that link has died: once by itself, then on "Thử lại".
class EphemeralImage extends ConsumerStatefulWidget {
  const EphemeralImage({
    super.key,
    required StaffFileKind this.kind,
    required String this.entityId,
    required String this.fileId,
    required this.semanticLabel,
    this.fit = BoxFit.cover,
  }) : url = null;

  /// A photo that is public anyway (reported content), so no link is asked
  /// for; what staff looked at still leaves nothing on the phone.
  const EphemeralImage.public({
    super.key,
    required Uri this.url,
    required this.semanticLabel,
    this.fit = BoxFit.cover,
  }) : kind = null,
       entityId = null,
       fileId = null;

  /// Null for a public photo, like [entityId] and [fileId].
  final StaffFileKind? kind;
  final String? entityId;
  final String? fileId;
  final Uri? url;
  final String semanticLabel;
  final BoxFit fit;

  @override
  ConsumerState<EphemeralImage> createState() => _EphemeralImageState();
}

class _EphemeralImageState extends ConsumerState<EphemeralImage> {
  /// A public photo has no end.
  static final _never = DateTime.utc(9999);

  StaffFileUrl? _link;

  /// Built once per link: a new decode width would download the file again.
  ImageProvider? _image;
  bool _failed = false;

  /// The link the current one replaced had died: no second try by itself.
  bool _renewed = false;

  /// Answers of an earlier request or image are ignored.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  @override
  void didUpdateWidget(EphemeralImage old) {
    super.didUpdateWidget(old);
    if (old.kind != widget.kind ||
        old.entityId != widget.entityId ||
        old.fileId != widget.fileId ||
        old.url != widget.url) {
      _renewed = false;
      unawaited(_open());
    }
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }

  void _drop() {
    _generation++;
    unawaited(_image?.evict());
    _image = null;
    _link = null;
    _failed = false;
  }

  /// Asks for a new link. Callers rebuild.
  Future<void> _open() async {
    _drop();
    final generation = _generation;
    bool current() => mounted && generation == _generation;
    if (widget.url case final url?) {
      _link = StaffFileUrl(url: url, expiresAt: _never);
      return;
    }
    try {
      final link = await ref
          .read(staffFileRepositoryProvider)
          .open(
            widget.kind!,
            entityId: widget.entityId!,
            fileId: widget.fileId!,
          );
      if (current()) setState(() => _link = link);
    } on Object catch (e) {
      if (!current()) return;
      setState(() => _failed = true);
      await handleStaffFailure(ref, e);
    }
  }

  /// The storage refused it, or its time is over by this phone's clock (which
  /// may be wrong, so the refusal counts on its own).
  bool _isDead(StaffFileUrl link, Object? error) =>
      (error is NetworkImageLoadException &&
          const {400, 401, 403}.contains(error.statusCode)) ||
      !ref.read(clockProvider)().isBefore(link.expiresAt);

  void _onImageError(int generation, Object error) {
    if (!mounted || generation != _generation || _failed) return;
    final link = _link;
    if (link != null && !_renewed && _isDead(link, error)) {
      _renewed = true;
      setState(() => unawaited(_open()));
    } else {
      setState(() {
        _failed = true;
        // A dead link is not tried again; a live one is, without a new entry
        // in the server's log.
        if (link != null && _isDead(link, error)) _link = null;
      });
    }
  }

  void _retry() => setState(() {
    final link = _link;
    if (link != null && !_isDead(link, null)) {
      _drop();
      _link = link;
    } else {
      _renewed = false;
      unawaited(_open());
    }
  });

  ImageProvider _provide(
    BuildContext context,
    StaffFileUrl link,
    double width,
  ) {
    final shown = width.isFinite ? width : MediaQuery.sizeOf(context).width;
    final pixels = (shown * MediaQuery.devicePixelRatioOf(context)).ceil();
    return ResizeImage.resizeIfNeeded(
      pixels > 0 ? pixels : null,
      null,
      NetworkImage(link.url.toString()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fill = Theme.of(context).colorScheme.secondary;
    if (_failed) return PhotoRetryTile(fill: fill, onRetry: _retry);
    final link = _link;
    if (link == null) return _Loading(fill: fill);
    return LayoutBuilder(
      builder: (context, constraints) {
        final generation = _generation;
        return Image(
          key: ValueKey(generation),
          image: _image ??= _provide(context, link, constraints.maxWidth),
          fit: widget.fit,
          width: double.infinity,
          height: double.infinity,
          semanticLabel: widget.semanticLabel,
          frameBuilder: (_, child, frame, _) =>
              frame == null ? _Loading(fill: fill) : child,
          errorBuilder: (_, error, _) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _onImageError(generation, error),
            );
            return _Loading(fill: fill);
          },
        );
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.fill});

  final Color fill;

  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: fill, child: const SizedBox.expand());
}
