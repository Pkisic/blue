import 'package:blue_chat/core/chat_message.dart';
import 'package:blue_chat/core/chat_transport.dart';
import 'package:blue_chat/core/password_proof.dart';
import 'package:blue_chat/core/protocol.dart';
import 'package:blue_chat/core/room_client.dart';
import 'package:blue_chat/core/room_host.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_transport.dart';
import 'test_helpers.dart';

void main() {
  test(
      'host creates a room with name and password and it is discoverable by name',
      () async {
    final h = Harness(roomName: 'Picnic');
    await h.startHost();

    final client = RoomClient(h.network.peer('j1'));
    final rooms = <DiscoveredRoom>[];
    client.discoverRooms().listen(rooms.add);
    await pumpEventQueue();

    expect(rooms.map((r) => r.roomName), ['Picnic']);
    expect(rooms.single.endpointId, 'host');
    expect(h.host.roomName, 'Picnic');
  });

  test(
      'joining with the right password makes the joiner a member and both sides see "<name> joined"',
      () async {
    final h = Harness();
    await h.startHost();

    final ana = await h.join('j1', 'Ana');

    expect(ana.result, JoinResult.joined);
    expect(ana.client.isJoined, isTrue);
    expect(h.host.memberNames, ['Ana']);
    expect(h.hostLog, [ChatMessage.system('Ana joined')]);
    expect(ana.log, [ChatMessage.system('Ana joined')]);

    final bo = await h.join('j2', 'Bo');
    expect(bo.result, JoinResult.joined);
    expect(h.host.memberNames, ['Ana', 'Bo']);
    expect(ana.log.last, ChatMessage.system('Bo joined'));
    expect(bo.log, [ChatMessage.system('Bo joined')]);
  });

  test(
      'joining with a wrong password returns wrongPassword and the joiner receives no room messages',
      () async {
    final h = Harness(password: 'right');
    await h.startHost();
    final ana = await h.join('j1', 'Ana');

    final eve = await h.join('j2', 'Eve', password: 'wrong');
    expect(eve.result, JoinResult.wrongPassword);
    expect(eve.client.isJoined, isFalse);
    expect(h.host.memberNames, ['Ana']);
    expect(h.network.isLinked('host', 'j2'), isFalse);

    await h.host.send('secret plans');
    await ana.client.send('more secrets');
    await pumpEventQueue();

    expect(eve.log, isEmpty);
    expect(
        h.network.frames.where((f) => f.to == 'j2').map((f) {
          return Frame.decode(f.bytes);
        }).whereType<ChatFrame>(),
        isEmpty);
    expect(h.hostLog.whereType<ChatMessage>().map((m) => m.text),
        isNot(contains('Eve joined')));
  });

  test(
      'text from any member reaches every member in send order labelled with sender name, relayed by host',
      () async {
    final h = Harness();
    await h.startHost(hostName: 'Hana');
    final ana = await h.join('j1', 'Ana');
    final bo = await h.join('j2', 'Bo');
    final cy = await h.join('j3', 'Cy');
    for (final log in [h.hostLog, ana.log, bo.log, cy.log]) {
      log.clear();
    }

    await ana.client.send('a1');
    await ana.client.send('a2');
    await ana.client.send('a3');
    await pumpEventQueue();
    await h.host.send('h1');
    await bo.client.send('b1');
    await bo.client.send('b2');
    await pumpEventQueue();

    final expected = [
      ChatMessage.text('Ana', 'a1'),
      ChatMessage.text('Ana', 'a2'),
      ChatMessage.text('Ana', 'a3'),
      ChatMessage.text('Hana', 'h1'),
      ChatMessage.text('Bo', 'b1'),
      ChatMessage.text('Bo', 'b2'),
    ];
    expect(h.hostLog, expected);
    expect(ana.log, expected);
    expect(bo.log, expected);
    expect(cy.log, expected);

    // Joiners only talk to the host; the host relays.
    expect(h.network.frames.every((f) => f.from == 'host' || f.to == 'host'),
        isTrue);
  });

  test(
      'the host labels relayed text with the member name, not the frame sender',
      () async {
    final h = Harness();
    await h.startHost();
    final ana = await h.join('j1', 'Ana');

    // A hand-rolled peer joins correctly and then lies about the sender.
    final raw = h.network.peer('raw');
    final replies = <Frame?>[];
    raw.incoming.listen((m) => replies.add(Frame.decode(m.bytes)));
    await raw.connect('host');
    await raw.send('host', const JoinRequestFrame('Mal').encode());
    await pumpEventQueue();
    final challenge = replies.whereType<ChallengeFrame>().single;
    final verifier = PasswordVerifier.derive(h.roomName, h.password);
    await raw.send(
        'host', ProofFrame(verifier.proof(challenge.nonce, 'Mal')).encode());
    await pumpEventQueue();
    expect(replies.whereType<AcceptedFrame>(), hasLength(1));
    ana.log.clear();

    await raw.send(
        'host', const ChatFrame(sender: 'Ana', text: 'fake').encode());
    await pumpEventQueue();
    expect(ana.log, [ChatMessage.text('Mal', 'fake')]);
  });

  test(
      'when a member leaves or loses connection the remaining members see "<name> left"',
      () async {
    final h = Harness();
    await h.startHost();
    final ana = await h.join('j1', 'Ana');
    final bo = await h.join('j2', 'Bo');
    final cy = await h.join('j3', 'Cy');
    for (final log in [h.hostLog, ana.log, bo.log, cy.log]) {
      log.clear();
    }

    await bo.client.leave();
    await pumpEventQueue();
    expect(h.hostLog, [ChatMessage.system('Bo left')]);
    expect(ana.log, [ChatMessage.system('Bo left')]);
    expect(cy.log, [ChatMessage.system('Bo left')]);
    expect(h.host.memberNames, ['Ana', 'Cy']);

    h.network.dropConnection('j3');
    await pumpEventQueue();
    expect(h.hostLog,
        [ChatMessage.system('Bo left'), ChatMessage.system('Cy left')]);
    expect(ana.log,
        [ChatMessage.system('Bo left'), ChatMessage.system('Cy left')]);
    expect(h.host.memberNames, ['Ana']);

    h.network.dropConnection('host');
    await pumpEventQueue();
    expect(ana.log.last, ChatMessage.system('Hana left'));
    expect(ana.client.isJoined, isFalse);
  });

  test('empty or whitespace-only names, room names and messages are rejected',
      () async {
    final network = FakeNetwork();
    RoomHost make({String host = 'Hana', String room = 'Room'}) => RoomHost(
          network.peer('h${network.frames.length}${host.length}${room.length}'),
          hostName: host,
          roomName: room,
          password: 'pw',
        );
    expect(() => make(host: ''), throwsArgumentError);
    expect(() => make(host: '   '), throwsArgumentError);
    expect(() => make(room: ''), throwsArgumentError);
    expect(() => make(room: ' \t\n'), throwsArgumentError);

    final h = Harness();
    await h.startHost();
    final client = RoomClient(h.network.peer('j1'));
    const room = DiscoveredRoom(endpointId: 'host', roomName: 'Blue room');
    expect(() => client.join(room, name: '  ', password: h.password),
        throwsArgumentError);
    expect(() => client.join(room, name: '', password: h.password),
        throwsArgumentError);

    final ana = await h.join('j2', 'Ana');
    expect(ana.result, JoinResult.joined);
    expect(() => ana.client.send(''), throwsArgumentError);
    expect(() => ana.client.send('   '), throwsArgumentError);
    expect(() => h.host.send(' \n '), throwsArgumentError);

    // A blank name sent over the wire is rejected by the host.
    final raw = h.network.peer('raw');
    final replies = <Frame?>[];
    raw.incoming.listen((m) => replies.add(Frame.decode(m.bytes)));
    await raw.connect('host');
    await raw.send('host', const JoinRequestFrame('   ').encode());
    await pumpEventQueue();
    expect(replies.single, isA<RejectedFrame>());
    expect(h.network.isLinked('raw', 'host'), isFalse);
    expect(h.host.memberNames, ['Ana']);

    await pumpEventQueue();
    expect(ana.log.where((m) => !m.isSystem), isEmpty);
  });

  test(
      'host broadcasts the member list on join and leave, clients expose it, and the room is re-advertised with its member count',
      () async {
    final h = Harness();
    await h.startHost(hostName: 'Hana');
    final hostLists = <List<String>>[];
    h.host.members.listen(hostLists.add);
    expect(h.host.roomMembers, ['Hana']);

    final ana = await h.join('j1', 'Ana');
    final anaLists = <List<String>>[];
    ana.client.members.listen(anaLists.add);
    expect(ana.client.memberNames, ['Hana', 'Ana']);

    final bo = await h.join('j2', 'Bo');
    expect(h.host.roomMembers, ['Hana', 'Ana', 'Bo']);
    expect(ana.client.memberNames, ['Hana', 'Ana', 'Bo']);
    expect(bo.client.memberNames, ['Hana', 'Ana', 'Bo']);
    expect(anaLists.last, ['Hana', 'Ana', 'Bo']);

    final watcher = h.network.peer('w');
    final seen = <DiscoveredRoom>[];
    watcher.discoverRooms().listen(seen.add);
    await pumpEventQueue();
    expect(seen.last.memberCount, 3);

    await bo.client.leave();
    await pumpEventQueue();
    expect(h.host.roomMembers, ['Hana', 'Ana']);
    expect(ana.client.memberNames, ['Hana', 'Ana']);
    expect(hostLists.last, ['Hana', 'Ana']);
    expect(seen.last.memberCount, 2);
    expect(seen.last.endpointId, 'host');
  });

  test('client connection stream goes false when the host link is lost',
      () async {
    final h = Harness();
    await h.startHost();
    final client = RoomClient(h.network.peer('j1'));
    final states = <bool>[];
    client.connection.listen(states.add);
    final room = await client.discoverRooms().first;
    final result = await client.join(room, name: 'Ana', password: h.password);
    await pumpEventQueue();
    expect(result, JoinResult.joined);
    expect(states, [true]);

    h.network.dropConnection('j1');
    await pumpEventQueue();
    expect(states, [true, false]);
    expect(client.isJoined, isFalse);

    client.dispose();
  });
}
