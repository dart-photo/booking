import 'package:photobooking/data/config/app_config.dart';

/// What an uploaded photo is for. The call site picks one; it decides the
/// longest side, JPEG quality, size ceiling and cache header of the upload.
///
/// The numbers come from the API config (`GET /v1/config` `upload.purposes`,
/// be#65), the same limits the server enforces on upload.
enum ImagePurpose {
  avatar('avatar'),
  chat('chat'),
  share('share'),
  deliverySample('delivery_sample'),
  portfolio('portfolio'),
  document('document'),
  claimProof('claim_proof'),
  viewpointPhoto('viewpoint_photo'),
  spotPhoto('spot_photo');

  const ImagePurpose(this.code);

  /// Stored as `customMetadata.purpose` on the object.
  final String code;

  /// The config's limits for this purpose; a [StateError] naming it when the
  /// server does not list it.
  UploadPurposeSpec get spec {
    for (final p in AppConfig.current.uploadPurposes) {
      if (p.code == code) return p;
    }
    throw StateError('upload purpose $code is missing from the config');
  }

  /// Longest side in pixels; smaller photos are never upscaled.
  int get longSide => spec.longSide;

  /// JPEG quality of the first encode (the fit loop may lower it).
  int get quality => spec.quality;

  /// Largest file the app will upload for this purpose.
  int get maxBytes => spec.maxBytes;

  /// `public` for images anyone may see, `private` for chat, samples and
  /// documents (kept out of shared caches).
  bool get publicCache => spec.visibility == 'public';

  /// File names are never reused for other content, so a year is safe.
  String get cacheControl =>
      '${publicCache ? 'public' : 'private'}, max-age=31536000';
}
