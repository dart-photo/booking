// lib/data/map/pin_image.dart
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/painting.dart';
import 'package:photobooking/core/theme/tokens.g.dart';
import 'package:photobooking/data/map/map_scene.dart';

/// Image pixels per logical pixel of a drawn face: sharp on every phone.
const double kPinImageRatio = 3;

const double _size = 44;
const double _ring = 3;

/// The PNG of [face]: a disc of [kPinImageRatio] × 44 pixels in [color] with
/// the figure, or the photo inside a ring of [color]. Without its photo (none,
/// or it did not load within [photoTimeout]) it shows the initial.
Future<Uint8List> drawPinImage(
  PinFace face,
  Color color, {
  ImageProvider Function(String url) photo = _cached,
  Duration photoTimeout = const Duration(seconds: 10),
}) async {
  final url = face.photoUrl;
  final image = url == null ? null : await _load(photo(url), photoTimeout);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(kPinImageRatio);
  const center = Offset(_size / 2, _size / 2);
  // A light rim: the map under it can have any colour.
  canvas
    ..drawCircle(center, _size / 2, Paint()..color = AppColors.surface)
    ..drawCircle(center, _size / 2 - 1.5, Paint()..color = color);
  if (image != null) {
    final inside = Rect.fromCircle(
      center: center,
      radius: _size / 2 - 1.5 - _ring,
    );
    canvas
      ..clipPath(Path()..addOval(inside))
      ..drawImageRect(
        image.image,
        _middle(image.image),
        inside,
        Paint()..filterQuality = FilterQuality.medium,
      );
  } else {
    _drawText(canvas, center, face);
  }
  final picture = recorder.endRecording();
  final side = (_size * kPinImageRatio).round();
  final drawn = await picture.toImage(side, side);
  try {
    final data = await drawn.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  } finally {
    drawn.dispose();
    picture.dispose();
    image?.dispose();
  }
}

/// The PNG of a beam of light in [color], fading upwards from the middle: laid
/// under the user's dot and turned to where the phone points.
Future<Uint8List> drawHeadingBeam(Color color) async {
  const side = 72.0;
  const center = Offset(side / 2, side / 2);
  final reach = Rect.fromCircle(center: center, radius: side / 2);
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
    ..scale(kPinImageRatio)
    ..drawArc(
      reach,
      -math.pi / 2 - math.pi / 6,
      math.pi / 3,
      true,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.75), color.withValues(alpha: 0)],
        ).createShader(reach),
    );
  final picture = recorder.endRecording();
  final px = (side * kPinImageRatio).round();
  final drawn = await picture.toImage(px, px);
  try {
    final data = await drawn.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  } finally {
    drawn.dispose();
    picture.dispose();
  }
}

ImageProvider _cached(String url) => CachedNetworkImageProvider(url);

void _drawText(Canvas canvas, Offset center, PinFace face) {
  final icon = face.icon;
  final text = TextPainter(
    text: TextSpan(
      text: icon == null ? face.initial : String.fromCharCode(icon.codePoint),
      style: TextStyle(
        color: AppColors.surface,
        fontSize: icon == null ? 20 : 28,
        height: 1,
        fontWeight: FontWeight.w700,
        fontFamily: icon?.fontFamily,
        package: icon?.fontPackage,
        fontVariations: icon == null
            ? null
            : const [FontVariation('FILL', 1), FontVariation('wght', 600)],
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  text
    ..paint(canvas, center - text.size.center(Offset.zero))
    ..dispose();
}

/// The largest square in the middle of [image].
Rect _middle(ui.Image image) {
  final side = math.min(image.width, image.height).toDouble();
  return Rect.fromCenter(
    center: Offset(image.width / 2, image.height / 2),
    width: side,
    height: side,
  );
}

Future<ImageInfo?> _load(ImageProvider provider, Duration timeout) {
  final done = Completer<ImageInfo?>();
  final stream = provider.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  late final Timer timer;
  void finish(ImageInfo? image) {
    if (done.isCompleted) {
      image?.dispose();
      return;
    }
    timer.cancel();
    done.complete(image);
    // Not while the stream is telling its listeners.
    scheduleMicrotask(() => stream.removeListener(listener));
  }

  listener = ImageStreamListener(
    (image, _) => finish(image),
    onError: (_, _) => finish(null),
  );
  timer = Timer(timeout, () => finish(null));
  stream.addListener(listener);
  return done.future;
}
