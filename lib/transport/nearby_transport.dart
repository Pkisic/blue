import 'dart:async';
import 'dart:typed_data';

import 'package:nearby_connections/nearby_connections.dart';

import '../core/chat_transport.dart';
import 'endpoint_name.dart';

/// [ChatTransport] on Google Nearby Connections (P2P_STAR: one host, many
/// joiners). Connections are accepted on both sides automatically; the room
/// password is checked by the core protocol, not by Nearby.
class NearbyTransport implements ChatTransport {
  NearbyTransport({Nearby? nearby}) : _nearby = nearby ?? Nearby();

  static const _serviceId = 'app.blue.rooms';
  static const _strategy = Strategy.P2P_STAR;

  final Nearby _nearby;
  final _incoming = StreamController<IncomingBytes>.broadcast();
  final _disconnected = StreamController<String>.broadcast();
  final Map<String, Completer<void>> _pendingConnects = {};
  String? _advertisedName;
  StreamController<DiscoveredRoom>? _discovery;

  @override
  Stream<IncomingBytes> get incoming => _incoming.stream;

  @override
  Stream<String> get disconnected => _disconnected.stream;

  @override
  Future<void> advertise(String roomName, {int memberCount = 1}) async {
    final name = encodeEndpointName(roomName, memberCount);
    if (name == _advertisedName) return;
    if (_advertisedName != null) await _nearby.stopAdvertising();
    _advertisedName = name;
    await _nearby.startAdvertising(
      name,
      _strategy,
      serviceId: _serviceId,
      onConnectionInitiated: (id, _) => _accept(id),
      onConnectionResult: _onConnectionResult,
      onDisconnected: _onDisconnected,
    );
  }

  @override
  Future<void> stop() async {
    if (_advertisedName != null) {
      _advertisedName = null;
      await _nearby.stopAdvertising();
    }
    await _discovery?.close();
    _discovery = null;
  }

  @override
  Stream<DiscoveredRoom> discoverRooms() {
    _discovery?.close();
    late final StreamController<DiscoveredRoom> controller;
    controller = StreamController<DiscoveredRoom>(
      onListen: () {
        _nearby.startDiscovery(
          'blue',
          _strategy,
          serviceId: _serviceId,
          onEndpointFound: (id, endpointName, serviceId) {
            if (serviceId != _serviceId || controller.isClosed) return;
            final decoded = decodeEndpointName(endpointName);
            controller.add(DiscoveredRoom(
              endpointId: id,
              roomName: decoded.roomName,
              memberCount: decoded.memberCount,
            ));
          },
          onEndpointLost: (_) {},
        ).catchError((Object e) {
          if (!controller.isClosed) controller.addError(e);
          return false;
        });
      },
      onCancel: () async {
        if (identical(_discovery, controller)) _discovery = null;
        await _nearby.stopDiscovery();
      },
    );
    _discovery = controller;
    return controller.stream;
  }

  @override
  Future<void> connect(String endpointId) async {
    final done = _pendingConnects[endpointId] = Completer<void>();
    final requested = await _nearby.requestConnection(
      'blue',
      endpointId,
      onConnectionInitiated: (id, _) => _accept(id),
      onConnectionResult: _onConnectionResult,
      onDisconnected: _onDisconnected,
    );
    if (!requested) {
      _pendingConnects.remove(endpointId);
      throw StateError('connection request to $endpointId failed');
    }
    return done.future;
  }

  @override
  Future<void> send(String endpointId, Uint8List bytes) =>
      _nearby.sendBytesPayload(endpointId, bytes);

  @override
  Future<void> disconnect(String endpointId) =>
      _nearby.disconnectFromEndpoint(endpointId);

  void _accept(String endpointId) {
    _nearby.acceptConnection(
      endpointId,
      onPayLoadRecieved: (id, payload) {
        final bytes = payload.bytes;
        if (payload.type == PayloadType.BYTES && bytes != null) {
          _incoming.add(IncomingBytes(id, bytes));
        }
      },
    );
  }

  void _onConnectionResult(String endpointId, Status status) {
    final pending = _pendingConnects.remove(endpointId);
    if (pending == null || pending.isCompleted) return;
    if (status == Status.CONNECTED) {
      pending.complete();
    } else {
      pending.completeError(StateError('connection to $endpointId: $status'));
    }
  }

  void _onDisconnected(String endpointId) {
    final pending = _pendingConnects.remove(endpointId);
    if (pending != null && !pending.isCompleted) {
      pending.completeError(StateError('$endpointId disconnected'));
    }
    _disconnected.add(endpointId);
  }
}
