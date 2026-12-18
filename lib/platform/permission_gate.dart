import 'package:permission_handler/permission_handler.dart';

/// Answers whether the radio permissions Blue needs are granted.
abstract class PermissionGate {
  Future<bool> isGranted();

  /// Asks the user; returns whether everything is granted afterwards.
  Future<bool> request();
}

/// [PermissionGate] over permission_handler for Nearby Connections.
class PermissionHandlerGate implements PermissionGate {
  static final List<Permission> _needed = [
    Permission.bluetoothScan,
    Permission.bluetoothAdvertise,
    Permission.bluetoothConnect,
    Permission.location,
    Permission.nearbyWifiDevices,
  ];

  // Permissions that do not exist on this SDK level report as restricted or
  // permanently denied without ever being asked; they are not needed there.
  static bool _ok(PermissionStatus s) =>
      s.isGranted || s.isLimited || s.isRestricted;

  @override
  Future<bool> isGranted() async {
    for (final p in _needed) {
      if (!_ok(await p.status)) return false;
    }
    return true;
  }

  @override
  Future<bool> request() async {
    final results = await _needed.request();
    return results.values.every(_ok);
  }
}
