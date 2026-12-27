// lib/data/staff/staff_paths.dart

/// Contract paths of the in-app back office (S23). Only what the phone may do
/// is declared here; the rest stays on the dashboard.
abstract final class StaffPaths {
  static const me = '/v1/staff/me';
}

/// Appended to `apiOperations` in wire.dart (the drift test checks each
/// against the contract).
const staffOperations = <(String, String)>[('GET', '/v1/staff/me')];
