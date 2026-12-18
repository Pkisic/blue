/// Checks and requests the radio permissions rooms need.
abstract class PermissionGate {
  /// Whether every needed permission is granted.
  Future<bool> check();

  /// Asks for the permissions; returns whether all are now granted.
  Future<bool> request();
}
