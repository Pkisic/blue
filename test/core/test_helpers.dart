import 'dart:async';

import 'package:blue_chat/core/chat_message.dart';
import 'package:blue_chat/core/room_client.dart';
import 'package:blue_chat/core/room_host.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_transport.dart';

/// A host plus helpers to start it and join clients over a [FakeNetwork].
class Harness {
  Harness({this.roomName = 'Blue room', this.password = 's3cret pass'});

  final String roomName;
  final String password;
  final FakeNetwork network = FakeNetwork();
  late final RoomHost host;
  final List<ChatMessage> hostLog = [];

  Future<void> startHost({String hostName = 'Hana'}) async {
    host = RoomHost(
      network.peer('host'),
      hostName: hostName,
      roomName: roomName,
      password: password,
    );
    host.messages.listen(hostLog.add);
    await host.start();
  }

  /// Joins a new client; returns the client, its result and its message log.
  Future<JoinedClient> join(String endpointId, String name,
      {String? password}) async {
    final client = RoomClient(network.peer(endpointId));
    final log = <ChatMessage>[];
    client.messages.listen(log.add);
    final room = await client
        .discoverRooms()
        .firstWhere((r) => r.roomName == roomName)
        .timeout(const Duration(seconds: 1));
    final result = await client.join(room,
        name: name, password: password ?? this.password);
    await pumpEventQueue();
    return JoinedClient(client, result, log);
  }
}

class JoinedClient {
  JoinedClient(this.client, this.result, this.log);

  final RoomClient client;
  final JoinResult result;
  final List<ChatMessage> log;
}
