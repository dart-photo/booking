import 'package:flutter/foundation.dart';
import 'package:photobooking/data/map/geo.dart';

/// A photo chosen from the gallery: a file on disk, never its bytes.
@immutable
class PickedImage {
  const PickedImage({
    required this.path,
    required this.name,
    this.sizeBytes,
    this.exifGps,
  });
  final String path;
  final String name;
  final int? sizeBytes;

  /// The Exif position of the ORIGINAL file, read before any re-encode (only
  /// a picker made for it fills this in).
  final MapPoint? exifGps;
}

abstract class ImagePickerPort {
  /// Opens the system gallery picker for up to [max] photos. They are already
  /// scaled to at most 2048 px on the long side and re-encoded as JPEG at
  /// quality 95 (a pre-pass; `MediaUploader` compresses for the final purpose).
  /// Empty when the user cancels.
  Future<List<PickedImage>> pickImages({required int max});

  /// Opens the rear camera for one photo (same 2048 px / quality 95 pre-pass
  /// as [pickImages]); null when the user cancels.
  Future<PickedImage?> takePhoto();
}

class FakeImagePicker implements ImagePickerPort {
  FakeImagePicker([List<List<PickedImage>> answers = const []])
    : galleryAnswers = List.of(answers);

  /// What [pickImages] answers, one list per call.
  final List<List<PickedImage>> galleryAnswers;

  /// What [takePhoto] answers, one per call (null = cancelled).
  final List<PickedImage?> cameraAnswers = [];
  int cameraCalls = 0;
  int calls = 0;
  final List<int> requestedMax = [];

  @override
  Future<List<PickedImage>> pickImages({required int max}) async {
    calls++;
    requestedMax.add(max);
    if (galleryAnswers.isEmpty) {
      return const [];
    }
    return galleryAnswers.removeAt(0).take(max).toList();
  }

  @override
  Future<PickedImage?> takePhoto() async {
    cameraCalls++;
    return cameraAnswers.isEmpty ? null : cameraAnswers.removeAt(0);
  }
}
