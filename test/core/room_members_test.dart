import 'package:blue_chat/core/chat_message.dart';
import 'package:blue_chat/core/chat_transport.dart';
import 'package:blue_chat/core/protocol.dart';
import 'package:blue_chat/core/room_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  test('host re-advertises the member count on join and leave', () async {
    final h = Harness(roomName: 'Kafa');
    await h.startHost(hostName: 'Ben');
    final watcher = RoomClient(h.network.peer('watcher'));
    final seen = <DiscoveredRoom>[];
    watcher.discoverRooms().listen(seen.add);
    await pumpEventQueue();
    expect(seen.last.memberCount, 1);

    final ana = await h.join('j1', 'Ana');
    await pumpEventQueue();
    expect(seen.last.memberCount, 2);
    expect(seen.last.endpointId, 'host');
    expect(seen.last.roomName, 'Kafa');

    await h.join('j2', 'Bo');
    await pumpEventQueue();
    expect(seen.last.memberCount, 3);

    await ana.client.leave();
    await pumpEventQueue();
    expect(seen.last.memberCount, 2);

    h.network.dropConnection('j2');
    await pumpEventQueue();
    expect(seen.last.memberCount, 1);
  });

  test('DiscoveredRoom has one member by default', () {
    const room = DiscoveredRoom(endpointId: 'e', roomName: 'r');
    expect(room.memberCount, 1);
  });

  test('accepted frame carries the member list and decodes without it',
      () async {
    final frame = Frame.decode(
        const AcceptedFrame('Ben', members: ['Ben', 'Ana']).encode());
    expect(frame, isA<AcceptedFrame>());
    expect((frame as AcceptedFrame).members, ['Ben', 'Ana']);
    expect(
        (Frame.decode(const AcceptedFrame('Ben').encode()) as AcceptedFrame)
            .members,
        isEmpty);
  });

  test('client receives the member list on accept and tracks joined/left',
      () async {
    final h = Harness(roomName: 'Kafa');
    await h.startHost(hostName: 'Ben');
    final hostChanges = <void>[];
    h.host.membersChanged.listen(hostChanges.add);

    final ana = await h.join('j1', 'Ana');
    expect(ana.client.hostName, 'Ben');
    expect(ana.client.roomName, 'Kafa');
    expect(ana.client.members, ['Ben', 'Ana']);
    expect(h.host.members, ['Ben', 'Ana']);

    final changes = <void>[];
    ana.client.membersChanged.listen(changes.add);
    final bo = await h.join('j2', 'Bo');
    expect(bo.client.members, ['Ben', 'Ana', 'Bo']);
    expect(ana.client.members, ['Ben', 'Ana', 'Bo']);
    expect(changes, isNotEmpty);

    await bo.client.leave();
    await pumpEventQueue();
    expect(ana.client.members, ['Ben', 'Ana']);
    expect(h.host.members, ['Ben', 'Ana']);
    expect(hostChanges.length, greaterThanOrEqualTo(3));
  });

  test('client connection goes false when the host drops', () async {
    final h = Harness();
    await h.startHost(hostName: 'Ben');
    final client = RoomClient(h.network.peer('j1'));
    expect(client.isConnected, isFalse);
    final states = <bool>[];
    client.connection.listen(states.add);
    final room = await client.discoverRooms().first;
    final result = await client.join(room, name: 'Ana', password: h.password);
    await pumpEventQueue();
    expect(result, JoinResult.joined);
    expect(client.isConnected, isTrue);

    final log = <ChatMessage>[];
    client.messages.listen(log.add);
    h.network.dropConnection('host');
    await pumpEventQueue();
    expect(client.isConnected, isFalse);
    expect(states, [true, false]);
    expect(log, [const ChatMessage.system('Ben left')]);
    expect(client.members, isNot(contains('Ben')));
  });
}
