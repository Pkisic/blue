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
    _transport.incoming.listen(_onIncoming);
    _transport.disconnected.listen(_onDisconnected);
  }

  final ChatTransport _transport;
  final _queue = SendQueue();
  final _messages = StreamController<ChatMessage>.broadcast();
  final _membersChanged = StreamController<void>.broadcast();
  final _connection = StreamController<bool>.broadcast();
  final List<String> _members = [];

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

  /// Whether the link to the host is up (only true while joined).
  bool get isConnected => _state == _State.joined;

  /// Emits [isConnected] whenever it changes.
  Stream<bool> get connection => _connection.stream;

  /// Name of the room being joined or joined.
  String? get roomName => _roomName;

  /// This client's own name in the room being joined or joined.
  String? get name => _name;

  /// Name of the host, known once joined.
  String? get hostName => _hostName;

  /// Everyone in the room as far as this client knows, host first.
  List<String> get members => List.unmodifiable(_members);

  /// Fires whenever [members] changes.
  Stream<void> get membersChanged => _membersChanged.stream;

  /// Rooms advertised nearby. Cancelling the subscription stops discovery
  /// without waiting for the radio to confirm.
  Stream<DiscoveredRoom> discoverRooms() {
    late final StreamController<DiscoveredRoom> controller;
    StreamSubscription<DiscoveredRoom>? source;
    controller = StreamController<DiscoveredRoom>(
      onListen: () {
        source = _transport.discoverRooms().listen(
              controller.add,
              onError: controller.addError,
              onDone: controller.close,
            );
      },
      onPause: () => source?.pause(),
      onResume: () => source?.resume(),
      onCancel: () {
        unawaited(source?.cancel());
      },
    );
    return controller.stream;
  }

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
    if (wasJoined) {
      _connection.add(false);
      _sendToHost(const LeaveFrame());
    }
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
        _trackMembers(text);
        _messages.add(ChatMessage.system(text));
      default:
        break;
    }
  }

  void _onHandshake(Frame? frame) {
    switch (frame) {
      case ChallengeFrame(:final nonce):
        final verifier = PasswordVerifier.derive(_roomName!, _password!);
        _sendToHost(ProofFrame(verifier.proof(nonce, _name!)));
      case AcceptedFrame(:final hostName, :final members):
        _hostName = hostName;
        _password = null;
        _state = _State.joined;
        _members
          ..clear()
          ..addAll(members.isEmpty ? [hostName] : members);
        _membersChanged.add(null);
        _connection.add(true);
        _finishJoin(JoinResult.joined);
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
      _connection.add(false);
      _trackMembers('$_hostName left');
      _messages.add(ChatMessage.system('$_hostName left'));
    }
  }

  /// Keeps [members] current from the host's "X joined" / "X left" lines.
  void _trackMembers(String text) {
    const joined = ' joined';
    const left = ' left';
    if (text.endsWith(joined)) {
      _members.add(text.substring(0, text.length - joined.length));
    } else if (text.endsWith(left)) {
      if (!_members.remove(text.substring(0, text.length - left.length))) {
        return;
      }
    } else {
      return;
    }
    _membersChanged.add(null);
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
