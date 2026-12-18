import 'dart:async';

import 'chat_message.dart';
import 'chat_transport.dart';
import 'password_proof.dart';
import 'protocol.dart';
import 'send_queue.dart';
import 'validation.dart';

/// Outcome of [RoomClient.join].
enum JoinResult {
  /// The password was right; the client is a member.
  joined,

  /// The host refused the password.
  wrongPassword,

  /// The host refused for another reason (for example an invalid name).
  rejected,

  /// The connection was lost before the host answered.
  connectionLost,
}

/// Finds rooms, joins one with a password and chats in it.
class RoomClient {
  RoomClient(this._transport) {
    _subscriptions
      ..add(_transport.incoming.listen(_onIncoming))
      ..add(_transport.disconnected.listen(_onDisconnected));
  }

  final ChatTransport _transport;
  final _queue = SendQueue();
  final _messages = StreamController<ChatMessage>.broadcast();
  final _members = StreamController<List<String>>.broadcast();
  final _connection = StreamController<bool>.broadcast();
  final List<StreamSubscription<Object>> _subscriptions = [];
  List<String> _memberNames = const [];

  _State _state = _State.idle;
  String? _hostEndpoint;
  String? _roomName;
  String? _hostName;
  String? _name;
  String? _password;
  Completer<JoinResult>? _join;

  /// Room messages; only emitted after the host accepted the join.
  Stream<ChatMessage> get messages => _messages.stream;

  bool get isJoined => _state == _State.joined;

  /// Everyone in the room as last sent by the host (host first).
  List<String> get memberNames => _memberNames;

  /// [memberNames], each time the host sends a new list.
  Stream<List<String>> get members => _members.stream;

  /// true when a join succeeds, false when the joined host is lost.
  Stream<bool> get connection => _connection.stream;

  /// Stops listening to the transport. The client is unusable afterwards.
  void dispose() {
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _subscriptions.clear();
  }

  /// Rooms advertised nearby.
  Stream<DiscoveredRoom> discoverRooms() => _transport.discoverRooms();

  /// Joins [room] as [name], proving knowledge of [password].
  Future<JoinResult> join(
    DiscoveredRoom room, {
    required String name,
    required String password,
  }) async {
    final cleanName = requireNonBlank(name, 'name');
    if (_state != _State.idle) throw StateError('already in a room');
    _state = _State.joining;
    _hostEndpoint = room.endpointId;
    _roomName = room.roomName;
    _name = cleanName;
    _password = password;
    final completer = _join = Completer<JoinResult>();
    try {
      await _transport.connect(room.endpointId);
    } on Object {
      _finishJoin(JoinResult.connectionLost);
      return completer.future;
    }
    _sendToHost(JoinRequestFrame(cleanName));
    return completer.future;
  }

  /// Sends [text] to the room. It is echoed locally right away.
  Future<void> send(String text) async {
    final body = requireNonBlank(text, 'message');
    if (_state != _State.joined) throw StateError('not in a room');
    _messages.add(ChatMessage.text(_name!, body));
    await _sendToHost(ChatFrame(sender: _name!, text: body));
  }

  /// Leaves the room.
  Future<void> leave() async {
    if (_state == _State.idle) return;
    final host = _hostEndpoint!;
    final wasJoined = _state == _State.joined;
    _state = _State.idle;
    _finishJoin(JoinResult.connectionLost);
    if (wasJoined) _sendToHost(const LeaveFrame());
    await _queue.add(() => _transport.disconnect(host));
  }

  void _onIncoming(IncomingBytes event) {
    if (_state == _State.idle || event.endpointId != _hostEndpoint) return;
    final frame = Frame.decode(event.bytes);
    if (_state == _State.joining) {
      _onHandshake(frame);
      return;
    }
    switch (frame) {
      case ChatFrame(:final sender, :final text):
        _messages.add(ChatMessage.text(sender, text));
      case SystemFrame(:final text):
        _messages.add(ChatMessage.system(text));
      case MembersFrame(:final names):
        _memberNames = List.unmodifiable(names);
        _members.add(_memberNames);
      default:
        break;
    }
  }

  void _onHandshake(Frame? frame) {
    switch (frame) {
      case ChallengeFrame(:final nonce):
        final verifier = PasswordVerifier.derive(_roomName!, _password!);
        _sendToHost(ProofFrame(verifier.proof(nonce, _name!)));
      case AcceptedFrame(:final hostName):
        _hostName = hostName;
        _password = null;
        _state = _State.joined;
        _finishJoin(JoinResult.joined);
        _connection.add(true);
      case RejectedFrame(:final reason):
        final host = _hostEndpoint!;
        _state = _State.idle;
        _finishJoin(
          reason == RejectedFrame.wrongPassword
              ? JoinResult.wrongPassword
              : JoinResult.rejected,
        );
        _queue.add(() => _transport.disconnect(host));
      default:
        break;
    }
  }

  void _onDisconnected(String endpointId) {
    if (endpointId != _hostEndpoint) return;
    final previous = _state;
    _state = _State.idle;
    if (previous == _State.joining) {
      _finishJoin(JoinResult.connectionLost);
    } else if (previous == _State.joined) {
      _messages.add(ChatMessage.system('$_hostName left'));
      _connection.add(false);
    }
  }

  void _finishJoin(JoinResult result) {
    _password = null;
    final completer = _join;
    _join = null;
    if (completer != null && !completer.isCompleted) completer.complete(result);
  }

  Future<void> _sendToHost(Frame frame) {
    final host = _hostEndpoint!;
    final bytes = frame.encode();
    return _queue.add(() => _transport.send(host, bytes));
  }
}

enum _State { idle, joining, joined }
