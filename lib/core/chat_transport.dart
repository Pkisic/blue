import 'dart:async';
import 'dart:typed_data';

/// A room found while discovering nearby hosts.
class DiscoveredRoom {
  const DiscoveredRoom({required this.endpointId, required this.roomName});

  final String endpointId;
  final String roomName;

  @override
  String toString() => 'DiscoveredRoom($endpointId, $roomName)';
}

/// A payload received from a connected endpoint.
class IncomingBytes {
  const IncomingBytes(this.endpointId, this.bytes);

  final String endpointId;
  final Uint8List bytes;
}

/// The radio link used by rooms. The real implementation will wrap
/// nearby_connections (advertise = host a room, discover = search rooms,
/// payloads = messages); tests use an in-memory fake.
abstract class ChatTransport {
  /// Makes this device discoverable as a room called [roomName].
  Future<void> advertise(String roomName);

  /// Stops advertising and discovering.
  Future<void> stop();

  /// Rooms advertised nearby, as they are found.
  Stream<DiscoveredRoom> discoverRooms();

  /// Opens a connection to [endpointId].
  Future<void> connect(String endpointId);

  /// Sends [bytes] to the connected [endpointId].
  Future<void> send(String endpointId, Uint8List bytes);

  /// Payloads received from connected endpoints.
  Stream<IncomingBytes> get incoming;

  /// Ids of endpoints whose connection was closed or lost.
  Stream<String> get disconnected;

  /// Closes the connection to [endpointId].
  Future<void> disconnect(String endpointId);
}
