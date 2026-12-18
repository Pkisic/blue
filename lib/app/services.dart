import '../core/chat_transport.dart';
import 'name_store.dart';
import 'permission_gate.dart';

/// The outside world the UI talks to. Real implementations live in
/// `real_services.dart`; tests pass fakes.
class AppServices {
  const AppServices({
    required this.transportFactory,
    required this.nameStore,
    required this.permissionGate,
  });

  /// Creates the radio link. Called once per app run.
  final ChatTransport Function() transportFactory;
  final NameStore nameStore;
  final PermissionGate permissionGate;
}
