import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/jpeg_tools.dart';
import 'package:photobooking/data/media/plugin_image_picker.dart';

/// The gallery picker of S29.09: it hands the ORIGINAL files over (no
/// resize or quality pre-pass, which would strip the Exif position) and
/// reads each one's GPS first. The photo that is stored and uploaded still
/// goes through the compressor, which strips the metadata.
class OriginalsImagePicker extends PluginImagePicker {
  OriginalsImagePicker({super.picker}) : super.originals();

  @override
  Future<List<PickedImage>> pickImages({required int max}) async {
    final picked = await super.pickImages(max: max);
    final out = <PickedImage>[];
    for (final p in picked) {
      MapPoint? gps;
      try {
        gps = jpegGps(await File(p.path).readAsBytes());
      } on Object {
        gps = null;
      }
      out.add(
        PickedImage(
          path: p.path,
          name: p.name,
          sizeBytes: p.sizeBytes,
          exifGps: gps,
        ),
      );
    }
    return out;
  }
}

final viewpointImagePickerProvider = Provider<ImagePickerPort>(
  (ref) => OriginalsImagePicker(),
);
