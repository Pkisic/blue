import 'dart:async';
import 'dart:typed_data';

import 'package:blue_chat/core/chat_transport.dart';

/// One payload sent over the fake network.
class SentFrame {
  SentFrame(this.from, this.to, this.bytes);

  final String from;
  final String to;
  final Uint8List bytes;
}

/// In-memory hub that links any number of [FakeTransport] peers.
class FakeNetwork {
  final Map<String, FakeTransport> _peers = {};
  final Map<String, DiscoveredRoom> _advertised = {};
  final Set<String> _links = {};
  final StreamController<DiscoveredRoom> _advertisements =
      StreamController<DiscoveredRoom>.broadcast();

  /// Every payload sent by any peer, in send order.
  final List<SentFrame> frames = [];

  /// Creates and registers a peer with the given endpoint id.
  FakeTransport peer(String endpointId) => FakeTransport(this, endpointId);

  bool isLinked(String a, String b) => _links.contains(_key(a, b));

  /// Simulates losing the radio link of [endpointId]: every peer linked to
  /// it, and the peer itself, gets a `disconnected` event.
  void dropConnection(String endpointId) {
    for (final other in _linkedPeers(endpointId)) {
      _unlink(endpointId, other);
      _peers[other]?._disconnected.add(endpointId);
      _peers[endpointId]?._disconnected.add(other);
    }
  }

  void _register(FakeTransport t) {
    if (_peers.containsKey(t.endpointId)) {
      throw StateError('duplicate endpoint ${t.endpointId}');
    }
    _peers[t.endpointId] = t;
  }

  Iterable<String> _linkedPeers(String id) =>
      _peers.keys.where((other) => other != id && isLinked(id, other)).toList();

  void _advertise(String id, String roomName, int memberCount) {
    final room = DiscoveredRoom(
      endpointId: id,
      roomName: roomName,
      memberCount: memberCount,
    );
    _advertised[id] = room;
    _advertisements.add(room);
  }

  /// Rooms currently advertised, by endpoint id.
  Map<String, DiscoveredRoom> get advertised => Map.unmodifiable(_advertised);

  void _link(String a, String b) => _links.add(_key(a, b));

  void _unlink(String a, String b) => _links.remove(_key(a, b));

  static String _key(String a, String b) =>
      a.compareTo(b) < 0 ? '$a|$b' : '$b|$a';
}

/// [ChatTransport] backed by a [FakeNetwork]. Delivery is asynchronous and
/// in send order per link.
class FakeTransport implements ChatTransport {
  FakeTransport(this.network, this.endpointId) {
    network._register(this);
  }

  final FakeNetwork network;
  final String endpointId;

  final StreamController<IncomingBytes> _incoming =
      StreamController<IncomingBytes>.broadcast();
  final StreamController<String> _disconnected =
      StreamController<String>.broadcast();
  final List<StreamController<DiscoveredRoom>> _discoveries = [];

  @override
  Stream<IncomingBytes> get incoming => _incoming.stream;

  @override
  Stream<String> get disconnected => _disconnected.stream;

  @override
  Future<void> advertise(String roomName, {int memberCount = 1}) async {
    network._advertise(endpointId, roomName, memberCount);
  }

  /// Number of discovery streams that are currently being listened to.
  int get activeDiscoveries =>
      _discoveries.where((c) => c.hasListener && !c.isClosed).length;

  @override
  Future<void> stop() async {
    network._advertised.remove(endpointId);
    for (final c in [..._discoveries]) {
      await c.close();
    }
    _discoveries.clear();
  }

  @override
  Stream<DiscoveredRoom> discoverRooms() {
    late final StreamController<DiscoveredRoom> controller;
    StreamSubscription<DiscoveredRoom>? sub;
    controller = StreamController<DiscoveredRoom>(
      onListen: () {
        network._advertised.forEach((id, room) {
          if (id != endpointId) controller.add(room);
        });
        sub = network._advertisements.stream
            .where((room) => room.endpointId != endpointId)
            .listen(controller.add);
      },
      onCancel: () {
        _discoveries.remove(controller);
        return sub?.cancel();
      },
    );
    _discoveries.add(controller);
    return controller.stream;
  }

  @override
  Future<void> connect(String otherId) async {
    if (!network._peers.containsKey(otherId)) {
      throw StateError('unknown endpoint $otherId');
    }
    network._link(endpointId, otherId);
  }

  @override
  Future<void> send(String otherId, Uint8List bytes) async {
    if (!network.isLinked(endpointId, otherId)) {
      throw StateError('$endpointId is not connected to $otherId');
    }
    final copy = Uint8List.fromList(bytes);
    network.frames.add(SentFrame(endpointId, otherId, copy));
    network._peers[otherId]!._incoming.add(IncomingBytes(endpointId, copy));
  }

  @override
  Future<void> disconnect(String otherId) async {
    if (!network.isLinked(endpointId, otherId)) return;
    network._unlink(endpointId, otherId);
    network._peers[otherId]?._disconnected.add(endpointId);
  }
}
