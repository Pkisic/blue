import 'dart:async';
import 'dart:typed_data';

import 'package:nearby_connections/nearby_connections.dart';

import '../core/chat_transport.dart';

/// [ChatTransport] over Google Nearby Connections (Android).
///
/// A room is advertised with the endpoint name `<members>|<room name>`.
/// Connections are accepted automatically: the password handshake in the
/// room core is the gate, not the radio layer.
class NearbyTransport implements ChatTransport {
  NearbyTransport({required this.localName, Nearby? nearby})
      : _nearby = nearby ?? Nearby();

  static const serviceId = 'com.example.blue_chat';
  static const _strategy = Strategy.P2P_STAR;

  /// The saved user name, used as this device's endpoint nickname.
  final String Function() localName;
  final Nearby _nearby;

  final _incoming = StreamController<IncomingBytes>.broadcast();
  final _disconnected = StreamController<String>.broadcast();
  final Map<String, Completer<void>> _connecting = {};
  bool _advertising = false;

  @override
  Stream<IncomingBytes> get incoming => _incoming.stream;

  @override
  Stream<String> get disconnected => _disconnected.stream;

  @override
  Future<void> advertise(String roomName, {int members = 1}) async {
    if (_advertising) await _nearby.stopAdvertising();
    _advertising = await _nearby.startAdvertising(
      encodeName(roomName, members),
      _strategy,
      serviceId: serviceId,
      onConnectionInitiated: _accept,
      onConnectionResult: _onConnectionResult,
      onDisconnected: _disconnected.add,
    );
  }

  @override
  Future<void> stop() async {
    _advertising = false;
    await _nearby.stopAdvertising();
    await _nearby.stopDiscovery();
  }

  @override
  Stream<DiscoveredRoom> discoverRooms() {
    late final StreamController<DiscoveredRoom> controller;
    controller = StreamController<DiscoveredRoom>(
      onListen: () async {
        try {
          await _nearby.startDiscovery(
            localName(),
            _strategy,
            serviceId: serviceId,
            onEndpointFound: (id, name, _) {
              final room = decodeName(id, name);
              if (room != null && !controller.isClosed) controller.add(room);
            },
            onEndpointLost: (_) {},
          );
        } on Object catch (e) {
          if (!controller.isClosed) controller.addError(e);
        }
      },
      onCancel: () => _nearby.stopDiscovery(),
    );
    return controller.stream;
  }

  @override
  Future<void> connect(String endpointId) async {
    final done = _connecting[endpointId] = Completer<void>();
    final requested = await _nearby.requestConnection(
      localName(),
      endpointId,
      onConnectionInitiated: _accept,
      onConnectionResult: _onConnectionResult,
      onDisconnected: _disconnected.add,
    );
    if (!requested) {
      _connecting.remove(endpointId);
      throw StateError('connection to $endpointId was not requested');
    }
    return done.future;
  }

  @override
  Future<void> send(String endpointId, Uint8List bytes) =>
      _nearby.sendBytesPayload(endpointId, bytes);

  @override
  Future<void> disconnect(String endpointId) =>
      _nearby.disconnectFromEndpoint(endpointId);

  void _accept(String endpointId, ConnectionInfo info) {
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
    final pending = _connecting.remove(endpointId);
    if (pending == null || pending.isCompleted) return;
    if (status == Status.CONNECTED) {
      pending.complete();
    } else {
      pending.completeError(StateError('connection $status'));
    }
  }

  /// `<members>|<room name>`; the room name may itself contain `|`.
  static String encodeName(String roomName, int members) =>
      '$members|$roomName';

  static DiscoveredRoom? decodeName(String endpointId, String name) {
    final bar = name.indexOf('|');
    if (bar <= 0) return null;
    final count = int.tryParse(name.substring(0, bar));
    final room = name.substring(bar + 1);
    if (count == null || room.trim().isEmpty) return null;
    return DiscoveredRoom(
      endpointId: endpointId,
      roomName: room,
      memberCount: count < 1 ? 1 : count,
    );
  }
}
