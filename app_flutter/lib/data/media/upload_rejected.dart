/// Why the server refused an upload for good (be#84). Retrying the same photo
/// never helps, so callers show the message instead of a "thử lại".
enum UploadRejection {
  /// The scan found a phone number, Zalo, link or QR code in the photo
  /// (`failed` with `failure: contact_info`, or `blocked`).
  contactInfo,

  /// The account may not upload photos for a while (`upload_suspended`).
  suspended,
}

class UploadRejected implements Exception {
  const UploadRejected.contactInfo()
    : kind = UploadRejection.contactInfo,
      until = null;

  const UploadRejected.suspended(DateTime this.until)
    : kind = UploadRejection.suspended;

  final UploadRejection kind;

  /// When the suspension ends (UTC); only for [UploadRejection.suspended].
  final DateTime? until;

  @override
  String toString() =>
      'UploadRejected($kind${until == null ? '' : ', $until'})';
}
