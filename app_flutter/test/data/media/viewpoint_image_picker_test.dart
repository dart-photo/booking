import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photobooking/data/media/viewpoint_image_picker.dart';

import '../../support/jpeg_fixtures.dart';

class _Plugin extends Fake implements ImagePicker {
  _Plugin(this.file);
  final File file;
  double? maxWidth;
  int? quality;
  int calls = 0;

  @override
  Future<List<XFile>> pickMultiImage({
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    int? limit,
    bool requestFullMetadata = true,
  }) async {
    calls++;
    this.maxWidth = maxWidth;
    quality = imageQuality;
    return [XFile(file.path)];
  }
}

void main() {
  test('the originals picker reads the GPS of the untouched file', () async {
    final dir = Directory.systemTemp.createTempSync('orig');
    addTearDown(() => dir.deleteSync(recursive: true));
    final f = File('${dir.path}/a.jpg')
      ..writeAsBytesSync(jpegWithGps(15.99769, 107.98811));
    final plugin = _Plugin(f);
    final picked = await OriginalsImagePicker(picker: plugin)
        .pickImages(max: 3);
    expect(plugin.maxWidth, isNull, reason: 'no resize pre-pass');
    expect(plugin.quality, isNull, reason: 'no re-encode pre-pass');
    expect(picked.single.exifGps!.lat, closeTo(15.99769, 1e-4));
    expect(picked.single.exifGps!.lng, closeTo(107.98811, 1e-4));
    expect(picked.single.path, f.path);
  });

  test('a photo without GPS has none', () async {
    final dir = Directory.systemTemp.createTempSync('orig');
    addTearDown(() => dir.deleteSync(recursive: true));
    final f = File('${dir.path}/a.jpg')..writeAsBytesSync(jpegWith());
    final picked = await OriginalsImagePicker(picker: _Plugin(f))
        .pickImages(max: 3);
    expect(picked.single.exifGps, isNull);
  });
}
