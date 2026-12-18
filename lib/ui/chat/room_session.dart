import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/chat_message.dart';
import '../../core/room_client.dart';
import '../../core/room_host.dart';

/// One room as the chat screen sees it, whether this device hosts it or
/// joined it. Create it before joining/starting so no message is missed.
class RoomSession extends ChangeNotifier {
  RoomSession.host(RoomHost host)
      : _host = host,
        _client = null {
    _subs
      ..add(host.messages.listen(_add))
      ..add(host.membersChanged.listen((_) => notifyListeners()));
  }

  RoomSession.client(RoomClient client)
      : _client = client,
        _host = null {
    _subs
      ..add(client.messages.listen(_add))
      ..add(client.membersChanged.listen((_) => notifyListeners()))
      ..add(client.connection.listen((_) => notifyListeners()));
  }

  final RoomHost? _host;
  final RoomClient? _client;
  final List<StreamSubscription<Object?>> _subs = [];
  final List<ChatMessage> _messages = [];
  bool _left = false;
  bool _disposed = false;

  String get roomName => _host?.roomName ?? _client!.roomName ?? '';

  String get myName => _host?.hostName ?? _client!.name ?? '';

  /// Everyone in the room, including this device.
  List<String> get members => _host?.members ?? _client!.members;

  List<ChatMessage> get messages => List.unmodifiable(_messages);

  /// The host is always connected; a joiner while its link is up.
  bool get connected => !_left && (_host != null || _client!.isConnected);

  Future<void> send(String text) async {
    if (!connected) return;
    final host = _host;
    if (host != null) {
      await host.send(text);
    } else {
      await _client!.send(text);
    }
  }

  /// Leaves (or, for the host, closes) the room. Safe to call twice.
  Future<void> leave() async {
    if (_left) return;
    _left = true;
    final host = _host;
    if (host != null) {
      await host.close();
    } else {
      await _client!.leave();
    }
  }

  void _add(ChatMessage message) {
    _messages.add(message);
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}
