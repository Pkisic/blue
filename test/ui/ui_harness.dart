import 'package:blue_chat/core/room_client.dart';
import 'package:blue_chat/core/room_host.dart';
import 'package:blue_chat/ui/app.dart';
import 'package:blue_chat/ui/widgets/bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_name_store.dart';
import '../fakes/fake_permission_gate.dart';
import '../fakes/fake_transport.dart';

/// Wires a [BlueApp] to a [FakeNetwork], a [FakeNameStore] and a
/// [FakePermissionGate]. The app's own endpoint id is 'me'.
class UiHarness {
  UiHarness({String? name = 'Ana', bool granted = true})
      : names = FakeNameStore(name),
        gate = FakePermissionGate(granted: granted);

  final FakeNetwork network = FakeNetwork();
  late final FakeTransport me = network.peer('me');
  final FakeNameStore names;
  final FakePermissionGate gate;

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      BlueApp(transport: me, nameStore: names, permissions: gate),
    );
    await settle(tester);
  }

  /// Starts a room hosted by another device.
  Future<RoomHost> hostRoom(
    String roomName, {
    String id = 'host',
    String hostName = 'Ben',
    String password = 'right',
  }) async {
    final host = RoomHost(
      network.peer(id),
      hostName: hostName,
      roomName: roomName,
      password: password,
    );
    await host.start();
    return host;
  }

  /// Joins the room advertised by endpoint 'me' from another device.
  Future<RoomClient> joinMyRoom(
    WidgetTester tester, {
    String id = 'ben',
    String name = 'Ben',
    String password = 'pw',
  }) async {
    final client = RoomClient(network.peer(id));
    final room =
        await client.discoverRooms().firstWhere((r) => r.endpointId == 'me');
    final result = await drive(
      tester,
      client.join(room, name: name, password: password),
    );
    expect(result, JoinResult.joined);
    await settle(tester);
    return client;
  }

  /// Creates a room from the home screen and lands on its chat screen.
  Future<void> createRoom(
    WidgetTester tester, {
    String roomName = 'Kafa',
    String password = 'pw',
  }) async {
    await tester.tap(find.byKey(const Key('create-room')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('create-name')), roomName);
    await tester.enterText(find.byKey(const Key('create-password')), password);
    await settle(tester);
    await tester.tap(find.byKey(const Key('create-confirm')));
    await settle(tester);
  }

  /// Joins a room shown on the home screen.
  Future<void> joinRoom(
    WidgetTester tester, {
    String id = 'host',
    String password = 'right',
  }) async {
    await tester.tap(find.byKey(Key('room-$id')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('join-password')), password);
    await settle(tester);
    await tester.tap(find.byKey(const Key('join-confirm')));
    await settle(tester);
  }
}

/// Waits for [future] while pumping frames, so work that depends on the
/// app (fake async microtasks and frames) keeps moving.
Future<T> drive<T>(WidgetTester tester, Future<T> future) async {
  var done = false;
  late T value;
  Object? error;
  future.then((v) {
    value = v;
    done = true;
  }, onError: (Object e) {
    error = e;
    done = true;
  });
  for (var i = 0; i < 100 && !done; i++) {
    await tester.idle();
    await tester.pump(const Duration(milliseconds: 10));
  }
  if (error != null) throw error!;
  if (!done) fail('future did not complete');
  return value;
}

/// Pumps frames for [steps] × 50 ms; never waits for the repeating pulse.
Future<void> settle(WidgetTester tester, [int steps = 10]) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// A phone-sized view (360 × 640 dp).
void usePhoneView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

Finder bubbleWith(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(Bubble));

Color? bubbleColor(WidgetTester tester, String text) {
  final box = tester.widget<Container>(find.descendant(
    of: bubbleWith(text),
    matching: find.byKey(const Key('bubble-box')),
  ));
  return (box.decoration! as BoxDecoration).color;
}

bool isWide(TextStyle? style) =>
    style?.fontVariations?.contains(const FontVariation('wdth', 125)) ?? false;
