// The pictures of the people on the meeting map.
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/map/map_scene.dart';
import 'package:photobooking/data/map/pin_image.dart';

const _red = Color(0xFFFF0000);
const _blue = Color(0xFF0000FF);

/// A photo of one colour, or one that never loads.
class _Photo extends ImageProvider<_Photo> {
  const _Photo({this.fails = false});

  final bool fails;

  @override
  Future<_Photo> obtainKey(ImageConfiguration _) async => this;

  @override
  ImageStreamCompleter loadImage(_Photo key, ImageDecoderCallback _) =>
      OneFrameImageStreamCompleter(_paint());

  Future<ImageInfo> _paint() async {
    if (fails) throw StateError('no photo');
    final r = ui.PictureRecorder();
    Canvas(r).drawPaint(Paint()..color = _blue);
    return ImageInfo(image: await r.endRecording().toImage(40, 20));
  }
}

Future<Color Function(double x, double y)> _pixels(
  Uint8List png, {
  int side = 132,
}) async {
  final codec = await ui.instantiateImageCodec(png);
  final image = (await codec.getNextFrame()).image;
  expect((image.width, image.height), (side, side));
  final data = (await image.toByteData())!;
  return (x, y) {
    final i = ((y * side).floor() * side + (x * side).floor()) * 4;
    return Color.fromARGB(
      data.getUint8(i + 3),
      data.getUint8(i),
      data.getUint8(i + 1),
      data.getUint8(i + 2),
    );
  };
}

void main() {
  testWidgets('the photo fills a ring of the person\'s colour', (tester) async {
    await tester.runAsync(() async {
      final at = await _pixels(
        await drawPinImage(
          const PinFace(photoUrl: 'x', initial: 'L'),
          _red,
          photo: (_) => const _Photo(),
        ),
      );
      expect(at(0.5, 0.5), _blue);
      expect(at(0.5, 0.07), _red);
      expect(at(0.01, 0.01).a, 0);
    });
  });

  testWidgets('without its photo the disc shows the initial', (tester) async {
    await tester.runAsync(() async {
      const face = PinFace(photoUrl: 'x', initial: 'L');
      final failed = await drawPinImage(
        face,
        _red,
        photo: (_) => const _Photo(fails: true),
      );
      expect((await _pixels(failed))(0.2, 0.5), _red);
      expect(failed, await drawPinImage(const PinFace(initial: 'L'), _red));
    });
  });

  testWidgets('each figure is its own picture', (tester) async {
    await tester.runAsync(() async {
      final loader = FontLoader(
        'packages/${AppIcons.car.fontPackage}/${AppIcons.car.fontFamily}',
      );
      expect(loader.family, isNotEmpty);
      final disc = await drawPinImage(const PinFace(icon: AppIcons.car), _red);
      expect((await _pixels(disc))(0.1, 0.5), _red);
    });
  });

  testWidgets('the beam of the direction points up and fades', (tester) async {
    await tester.runAsync(() async {
      final at = await _pixels(await drawHeadingBeam(_red), side: 216);
      expect(at(0.5, 0.35).a, greaterThan(at(0.5, 0.1).a));
      expect(at(0.5, 0.35).a, greaterThan(0));
      expect(at(0.5, 0.9).a, 0);
      expect(at(0.02, 0.5).a, 0);
    });
  });
}
