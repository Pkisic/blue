import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'chat_message.dart';
import 'chat_transport.dart';
import 'password_proof.dart';
import 'protocol.dart';
import 'send_queue.dart';
import 'validation.dart';

/// Hosts a password-protected room and relays messages between joiners.
class RoomHost {
  RoomHost(
    this._transport, {
    required String hostName,
    required String roomName,
    required String password,
    Random? random,
  })  : hostName = requireNonBlank(hostName, 'hostName'),
        roomName = requireNonBlank(roomName, 'roomName'),
        _verifier = PasswordVerifier.derive(
          requireNonBlank(roomName, 'roomName'),
          _requirePassword(password),
        ),
        _random = random;

  final ChatTransport _transport;
  final String hostName;
  final String roomName;
  final PasswordVerifier _verifier;
  final Random? _random;

  final _queue = SendQueue();
  final _messages = StreamController<ChatMessage>.broadcast();
  final _membersChanged = StreamController<void>.broadcast();
  final Map<String, _PendingJoin> _pending = {};
  final Map<String, String> _members = {};
  final List<StreamSubscription<Object>> _subscriptions = [];

  /// Everything shown in the host's own room view.
  Stream<ChatMessage> get messages => _messages.stream;

  /// Names of joined members, in join order (the host not included).
  List<String> get memberNames => List.unmodifiable(_members.values);

  /// Everyone in the room: the host first, then members in join order.
  List<String> get members => List.unmodifiable([hostName, ..._members.values]);

  /// Fires whenever [members] changes.
  Stream<void> get membersChanged => _membersChanged.stream;

  /// Starts advertising the room and accepting joiners.
  Future<void> start() async {
    if (_subscriptions.isNotEmpty) throw StateError('already started');
    _subscriptions
      ..add(_transport.incoming.listen(_onIncoming))
      ..add(_transport.disconnected.listen(_onDisconnected));
    await _transport.advertise(roomName);
  }

  /// Sends [text] from the host to every member.
  Future<void> send(String text) {
    final body = requireNonBlank(text, 'message');
    _messages.add(ChatMessage.text(hostName, body));
    return _broadcast(ChatFrame(sender: hostName, text: body));
  }

  /// Stops advertising and disconnects everyone.
  Future<void> close() async {
    // Not awaited: there is nothing to wait for, and awaiting a broadcast
    // cancel resumes outside the caller's zone (stalls fake-async tests).
    for (final sub in _subscriptions) {
      unawaited(sub.cancel());
    }
    _subscriptions.clear();
    final endpoints = {..._members.keys, ..._pending.keys};
    _members.clear();
    _pending.clear();
    await _transport.stop();
    for (final id in endpoints) {
      await _queue.add(() => _transport.disconnect(id));
    }
  }

  void _onIncoming(IncomingBytes event) {
    final id = event.endpointId;
    switch (Frame.decode(event.bytes)) {
      case JoinRequestFrame(:final name):
        _onJoinRequest(id, name);
      case ProofFrame(:final mac):
        _onProof(id, mac);
      case ChatFrame(:final text):
        _onChat(id, text);
      case LeaveFrame():
        if (_removeMember(id)) _queue.add(() => _transport.disconnect(id));
      default:
        break;
    }
  }

  void _onJoinRequest(String id, String rawName) {
    if (_members.containsKey(id)) return;
    if (!isNonBlank(rawName)) {
      _reject(id, RejectedFrame.invalidName);
      return;
    }
    final nonce = newNonce(_random);
    _pending[id] = _PendingJoin(rawName.trim(), nonce);
    _sendTo(id, ChallengeFrame(nonce));
  }

  void _onProof(String id, Uint8List mac) {
    final pending = _pending.remove(id);
    if (pending == null) return;
    if (!_verifier.verify(pending.nonce, pending.name, mac)) {
      _reject(id, RejectedFrame.wrongPassword);
      return;
    }
    _sendTo(id, AcceptedFrame(hostName, members: members));
    _members[id] = pending.name;
    _announce('${pending.name} joined');
    _onMembersChanged();
  }

  void _onChat(String id, String text) {
    final sender = _members[id];
    if (sender == null || !isNonBlank(text)) return;
    final body = text.trim();
    _messages.add(ChatMessage.text(sender, body));
    _broadcast(ChatFrame(sender: sender, text: body), except: id);
  }

  void _onDisconnected(String id) {
    _pending.remove(id);
    _removeMember(id);
  }

  /// Removes a member once; returns whether it was a member.
  bool _removeMember(String id) {
    final name = _members.remove(id);
    if (name == null) return false;
    _announce('$name left');
    _onMembersChanged();
    return true;
  }

  void _onMembersChanged() {
    _membersChanged.add(null);
    if (_subscriptions.isEmpty) return;
    _queue.add(
      () => _transport.advertise(roomName, memberCount: 1 + _members.length),
    );
  }

  void _announce(String text) {
    _messages.add(ChatMessage.system(text));
    _broadcast(SystemFrame(text));
  }

  void _reject(String id, String reason) {
    _sendTo(id, RejectedFrame(reason));
    _queue.add(() => _transport.disconnect(id));
  }

  Future<void> _broadcast(Frame frame, {String? except}) {
    final targets = _members.keys.where((id) => id != except).toList();
    final bytes = frame.encode();
    return _queue.add(() async {
      for (final id in targets) {
        await _transport.send(id, bytes).catchError((Object _) {});
      }
    });
  }

  Future<void> _sendTo(String id, Frame frame) {
    final bytes = frame.encode();
    return _queue.add(() => _transport.send(id, bytes));
  }

  static String _requirePassword(String password) {
    if (password.isEmpty) {
      throw ArgumentError.value(password, 'password', 'must not be empty');
    }
    return password;
  }
}

class _PendingJoin {
  _PendingJoin(this.name, this.nonce);

  final String name;
  final Uint8List nonce;
}
