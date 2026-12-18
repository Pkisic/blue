import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/chat_message.dart';
import '../core/chat_transport.dart';
import '../core/room_client.dart';
import '../core/room_host.dart';

/// Creates the periodic timer that drives reconnect attempts.
typedef PeriodicTimerFactory = Timer Function(
  Duration interval,
  void Function(Timer) tick,
);

/// Outcome of [ChatSession.join]: a session only when [result] is joined.
class JoinAttempt {
  const JoinAttempt(this.result, this.session);

  final JoinResult result;
  final ChatSession? session;
}

/// What the chat screen shows and does, over a [RoomHost] or [RoomClient].
abstract class ChatSession {
  ChatSession({
    required this.roomName,
    required this.selfName,
    required List<String> members,
  }) : members = ValueNotifier(List.unmodifiable(members));

  /// Hosts [host]'s room. A host session is always connected.
  factory ChatSession.host(RoomHost host) = _HostSession;

  /// Joins [room]; returns a session only when the password was right.
  /// While the link is lost the session retries the join every
  /// [retryEvery] with the same password, which it keeps in memory.
  static Future<JoinAttempt> join(
    ChatTransport transport,
    DiscoveredRoom room, {
    required String name,
    required String password,
    Duration retryEvery = const Duration(seconds: 3),
    PeriodicTimerFactory timer = Timer.periodic,
  }) async {
    final session = _ClientSession(
      RoomClient(transport),
      room,
      name: name.trim(),
      password: password,
      retryEvery: retryEvery,
      timer: timer,
    );
    final result = await session._join();
    if (result != JoinResult.joined) {
      session._release();
      return JoinAttempt(result, null);
    }
    return JoinAttempt(result, session);
  }

  final String roomName;

  /// The name this device uses in the room.
  final String selfName;

  /// Messages in arrival order.
  final ValueNotifier<List<ChatMessage>> messages = ValueNotifier(const []);

  /// Everyone in the room, host first.
  final ValueNotifier<List<String>> members;

  final ValueNotifier<bool> connected = ValueNotifier(true);

  bool _left = false;

  bool canSend(String text) => connected.value && text.trim().isNotEmpty;

  Future<void> send(String text);

  /// Leaves the room (a host closes it).
  Future<void> leave() async {
    if (_left) return;
    _left = true;
    await _leave();
  }

  /// Stops listening; leaves the room if that was not done yet.
  void dispose() {
    _release();
    if (!_left) unawaited(leave());
  }

  Future<void> _leave();

  void _release();

  void _add(ChatMessage m) => messages.value = List.unmodifiable([
        ...messages.value,
        m,
      ]);

  void _setMembers(List<String> names) {
    if (names.isNotEmpty) members.value = List.unmodifiable(names);
  }
}

class _HostSession extends ChatSession {
  _HostSession(this._host)
      : super(
          roomName: _host.roomName,
          selfName: _host.hostName,
          members: _host.roomMembers,
        ) {
    _subs
      ..add(_host.messages.listen(_add))
      ..add(_host.members.listen(_setMembers));
  }

  final RoomHost _host;
  final List<StreamSubscription<Object>> _subs = [];

  @override
  Future<void> send(String text) async {
    if (!canSend(text)) return;
    await _host.send(text);
  }

  @override
  Future<void> _leave() => _host.close();

  @override
  void _release() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
  }
}

class _ClientSession extends ChatSession {
  _ClientSession(
    this._client,
    this._room, {
    required String name,
    required String password,
    required Duration retryEvery,
    required PeriodicTimerFactory timer,
  })  : _password = password,
        _retryEvery = retryEvery,
        _timerFactory = timer,
        super(roomName: _room.roomName, selfName: name, members: [name]) {
    _subs
      ..add(_client.messages.listen(_add))
      ..add(_client.members.listen(_setMembers))
      ..add(_client.connection.listen(_onConnection));
  }

  final RoomClient _client;
  final DiscoveredRoom _room;
  final String _password;
  final Duration _retryEvery;
  final PeriodicTimerFactory _timerFactory;
  final List<StreamSubscription<Object>> _subs = [];
  Timer? _retry;
  bool _joining = false;

  Future<JoinResult> _join() async {
    _joining = true;
    try {
      return await _client.join(_room, name: selfName, password: _password);
    } finally {
      _joining = false;
    }
  }

  void _onConnection(bool up) {
    connected.value = up;
    if (up) {
      _retry?.cancel();
      _retry = null;
    } else if (!_left) {
      _retry ??= _timerFactory(_retryEvery, (_) {
        if (!_joining && !_left) _join();
      });
    }
  }

  @override
  Future<void> send(String text) async {
    if (!canSend(text) || !_client.isJoined) return;
    await _client.send(text);
  }

  @override
  Future<void> _leave() async {
    _retry?.cancel();
    _retry = null;
    await _client.leave();
  }

  @override
  void _release() {
    _retry?.cancel();
    _retry = null;
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _client.dispose();
  }
}
