import '../transport/nearby_transport.dart';
import 'file_name_store.dart';
import 'handler_permission_gate.dart';
import 'services.dart';

/// Services backed by the real plugins.
AppServices realServices() => AppServices(
      transportFactory: NearbyTransport.new,
      nameStore: FileNameStore(),
      permissionGate: HandlerPermissionGate(),
    );
