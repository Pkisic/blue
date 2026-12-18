import 'dart:convert';

import 'package:blue_chat/core/chat_transport.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_transport.dart';

void main() {
  test('FakeTransport links three in-memory peers and delivers bytes in order',
      () async {
    final network = FakeNetwork();
    final a = network.peer('a');
    final b = network.peer('b');
    final c = network.peer('c');

    final atB = <String>[];
    final atC = <String>[];
    final disconnectedAtA = <String>[];
    b.incoming
        .listen((m) => atB.add('${m.endpointId}:${utf8.decode(m.bytes)}'));
    c.incoming
        .listen((m) => atC.add('${m.endpointId}:${utf8.decode(m.bytes)}'));
    a.disconnected.listen(disconnectedAtA.add);

    await a.advertise('Room');
    final found = <DiscoveredRoom>[];
    b.discoverRooms().listen(found.add);
    await pumpEventQueue();
    expect(found.single.endpointId, 'a');
    expect(found.single.roomName, 'Room');

    await b.connect('a');
    await c.connect('a');
    for (var i = 0; i < 5; i++) {
      await a.send('b', utf8.encode('$i'));
      await a.send('c', utf8.encode('$i'));
    }
    await pumpEventQueue();
    expect(atB, ['a:0', 'a:1', 'a:2', 'a:3', 'a:4']);
    expect(atC, ['a:0', 'a:1', 'a:2', 'a:3', 'a:4']);
    expect(network.frames, hasLength(10));

    await b.disconnect('a');
    network.dropConnection('c');
    await pumpEventQueue();
    expect(disconnectedAtA, ['b', 'c']);
    expect(() => a.send('b', utf8.encode('x')), throwsStateError);
  });
}
