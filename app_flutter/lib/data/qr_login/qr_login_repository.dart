// lib/data/qr_login/qr_login_repository.dart
import 'package:photobooking/data/qr_login/qr_login.dart';

/// The phone side of the web dashboard QR sign-in (#436, S09.04). Every
/// failure leaves as a [QrLoginError].
abstract interface class QrLoginRepository {
  /// `previewQrLoginSession`: marks the session scanned by the caller and
  /// returns what to confirm.
  Future<QrLoginPreview> scan(QrLoginPayload payload);

  /// `approveQrLoginSession` with the number the user picked. A wrong number
  /// rejects the session (QrLoginError mismatch).
  Future<void> approve(QrLoginPayload payload, String matchCode);

  /// `rejectQrLoginSession` ("Không phải tôi").
  Future<void> reject(QrLoginPayload payload);
}
