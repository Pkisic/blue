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

  void _advertise(String id, String roomName, int members) {
    final room = DiscoveredRoom(
        endpointId: id, roomName: roomName, memberCount: members);
    _advertised[id] = room;
    _advertisements.add(room);
  }

  /// Whether [endpointId] is currently advertising a room.
  bool isAdvertising(String endpointId) => _advertised.containsKey(endpointId);

  /// Number of peers currently listening to a discovery stream.
  int get activeDiscoveries =>
      _peers.values.fold(0, (n, p) => n + p._activeDiscoveries);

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
  int _activeDiscoveries = 0;

  /// Whether this peer is listening to a discovery stream right now.
  bool get isDiscovering => _activeDiscoveries > 0;

  @override
  Stream<IncomingBytes> get incoming => _incoming.stream;

  @override
  Stream<String> get disconnected => _disconnected.stream;

  @override
  Future<void> advertise(String roomName, {int members = 1}) async {
    network._advertise(endpointId, roomName, members);
  }

  @override
  Future<void> stop() async {
    network._advertised.remove(endpointId);
    for (final c in _discoveries) {
      // Not awaited: close() on a cancelled controller never completes.
      c.close();
    }
    _discoveries.clear();
  }

  @override
  Stream<DiscoveredRoom> discoverRooms() {
    late final StreamController<DiscoveredRoom> controller;
    StreamSubscription<DiscoveredRoom>? sub;
    controller = StreamController<DiscoveredRoom>(
      onListen: () {
        _activeDiscoveries++;
        network._advertised.forEach((id, room) {
          if (id != endpointId) controller.add(room);
        });
        sub = network._advertisements.stream
            .where((room) => room.endpointId != endpointId)
            .listen(controller.add);
      },
      onCancel: () {
        _activeDiscoveries--;
        sub?.cancel();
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
