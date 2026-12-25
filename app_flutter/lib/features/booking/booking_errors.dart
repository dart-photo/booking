// User-facing text for a refused or failed booking transition.
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// The SnackBar line for [error] thrown by `transitionBooking`.
String bookingErrorText(Object error, AppLocalizations l10n) =>
    switch (bookingErrorOf(error)) {
      BookingErrorCode.deadlinePassed => l10n.detailErrorExpired,
      BookingErrorCode.notEligible => l10n.detailErrorNotEligible,
      BookingErrorCode.conflict => l10n.detailErrorConflict,
      BookingErrorCode.normalisationRequired => l10n.normalisationRequired,
      _ => l10n.detailErrorNetwork,
    };

/// An error carrying the already-translated message for the user; core's
/// confirmation sheet shows [userMessage] in its SnackBar.
class BookingActionError implements UserFacingError {
  const BookingActionError(this.message);

  final String message;

  @override
  String get userMessage => message;

  @override
  String toString() => message;
}

/// Runs [action] and rethrows any failure as a [BookingActionError] with
/// the text of [bookingErrorText], for use as a sheet's `onConfirm`.
Future<void> withBookingErrorText(
  AppLocalizations l10n,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (e) {
    throw BookingActionError(bookingErrorText(e, l10n));
  }
}
