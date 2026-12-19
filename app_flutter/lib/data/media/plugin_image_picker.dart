import 'package:image_picker/image_picker.dart';

import 'package:photobooking/data/media/image_picker_port.dart';

/// The system gallery picker (Android photo picker, iOS PHPicker) and, for
/// [takePhoto], the rear camera (the camera permission is asked by the OS the
/// first time).
class PluginImagePicker implements ImagePickerPort {
  PluginImagePicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker(),
      _prepass = true;

  /// Hands the picked files over as they are (no resize or re-encode), for a
  /// caller that reads their metadata first.
  PluginImagePicker.originals({ImagePicker? picker})
    : _picker = picker ?? ImagePicker(),
      _prepass = false;

  final bool _prepass;
  final ImagePicker _picker;

  // A pre-pass that bounds decode memory; the uploader's compressor makes the
  // final per-purpose JPEG, so this one stays near lossless.
  static const _longSide = 2048.0;
  static const _quality = 95;

  @override
  Future<List<PickedImage>> pickImages({required int max}) async {
    if (max <= 0) {
      return const [];
    }
    final List<XFile> files;
    if (max == 1) {
      final one = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: _prepass ? _longSide : null,
        maxHeight: _prepass ? _longSide : null,
        imageQuality: _prepass ? _quality : null,
      );
      files = [?one];
    } else {
      files = await _picker.pickMultiImage(
        maxWidth: _prepass ? _longSide : null,
        maxHeight: _prepass ? _longSide : null,
        imageQuality: _prepass ? _quality : null,
        limit: max,
      );
    }
    return [
      for (final f in files)
        PickedImage(path: f.path, name: f.name, sizeBytes: await f.length()),
    ];
  }

  @override
  Future<PickedImage?> takePhoto() async {
    final f = await _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.rear,
      maxWidth: _longSide,
      maxHeight: _longSide,
      imageQuality: _quality,
    );
    if (f == null) return null;
    return PickedImage(path: f.path, name: f.name, sizeBytes: await f.length());
  }
}
