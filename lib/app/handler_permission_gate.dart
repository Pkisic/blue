import 'package:permission_handler/permission_handler.dart';

import 'permission_gate.dart';

/// [PermissionGate] on permission_handler. Permissions that do not exist on
/// the running Android version are reported as granted by the plugin.
class HandlerPermissionGate implements PermissionGate {
  static final _needed = [
    Permission.bluetoothScan,
    Permission.bluetoothAdvertise,
    Permission.bluetoothConnect,
    Permission.nearbyWifiDevices,
    Permission.location,
  ];

  static bool _ok(PermissionStatus s) => s.isGranted || s.isLimited;

  @override
  Future<bool> check() async {
    for (final p in _needed) {
      if (!_ok(await p.status)) return false;
    }
    return true;
  }

  @override
  Future<bool> request() async {
    final result = await _needed.request();
    return result.values.every(_ok);
  }
}
