/// An error that already carries the text to show the user (translated).
/// Anything else is shown through `errorMessage`, never `toString()`.
abstract interface class UserFacingError implements Exception {
  String get userMessage;
}
