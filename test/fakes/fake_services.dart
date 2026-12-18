import 'package:blue_chat/app/name_store.dart';
import 'package:blue_chat/app/permission_gate.dart';
import 'package:blue_chat/app/services.dart';
import 'package:blue_chat/core/room_host.dart';
import 'package:blue_chat/ui/app.dart';
import 'package:blue_chat/ui/widgets/round_control.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_transport.dart';

/// [NameStore] kept in memory.
class InMemoryNameStore implements NameStore {
  InMemoryNameStore([this.name]);

  String? name;
  int saves = 0;

  @override
  Future<String?> load() async => name;

  @override
  Future<void> save(String value) async {
    saves++;
    name = value;
  }
}

/// [PermissionGate] whose answers are set by the test.
class FakePermissionGate implements PermissionGate {
  FakePermissionGate({this.granted = true, this.grantOnRequest = true});

  bool granted;
  bool grantOnRequest;
  int requests = 0;

  @override
  Future<bool> check() async => granted;

  @override
  Future<bool> request() async {
    requests++;
    granted = grantOnRequest;
    return granted;
  }
}

/// Everything a widget test needs: a fake network, this device's transport
/// and the in-memory services handed to [BlueApp].
class TestWorld {
  TestWorld({String? name = 'Ana', bool permitted = true})
      : names = InMemoryNameStore(name),
        gate = FakePermissionGate(granted: permitted);

  final FakeNetwork network = FakeNetwork();
  final InMemoryNameStore names;
  final FakePermissionGate gate;
  FakeTransport? _me;
  int transportsCreated = 0;

  /// This device's transport (created on first use).
  FakeTransport get me => _me ??= network.peer('me');

  late final AppServices services = AppServices(
    transportFactory: () {
      transportsCreated++;
      return me;
    },
    nameStore: names,
    permissionGate: gate,
  );

  /// Starts a room hosted by another device.
  Future<RoomHost> hostRoom({
    String endpointId = 'host',
    String hostName = 'Ben',
    String roomName = 'Kafa',
    String password = 'pw',
  }) async {
    final host = RoomHost(
      network.peer(endpointId),
      hostName: hostName,
      roomName: roomName,
      password: password,
    );
    await host.start();
    return host;
  }
}

/// Sets text scale and reduced motion for this test and resets them after.
void setAccessibility(
  WidgetTester tester, {
  double textScale = 1.0,
  bool disableAnimations = false,
}) {
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: disableAnimations);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

/// Sets a phone-sized view for this test.
void usePhoneSize(WidgetTester tester, {Size size = const Size(360, 720)}) {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Pumps [BlueApp] for [world]. The discovery pulse animates forever, so
/// this pumps fixed steps instead of settling.
Future<void> pumpBlue(WidgetTester tester, TestWorld world) async {
  await tester.pumpWidget(
    BlueApp(key: ObjectKey(world), services: world.services),
  );
  await settle(tester);
}

/// Lets async work (fake radio, stores) and short animations finish.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Finds the [RoundControl] with the given semantics label.
Finder control(String label) => find.byWidgetPredicate(
      (w) => w is RoundControl && w.semanticLabel == label,
    );

/// The text field whose hint is [hint].
Finder fieldWithHint(String hint) => find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.hintText == hint,
    );

/// Starts a room hosted by [hostName] and joins it from the app as Ana.
Future<RoomHost> joinKafa(
  WidgetTester tester,
  TestWorld world, {
  String hostName = 'Hana',
}) async {
  final host = await world.hostRoom(hostName: hostName);
  await pumpBlue(tester, world);
  await tester.tap(find.text('Kafa'));
  await settle(tester);
  await tester.enterText(fieldWithHint('Password'), 'pw');
  await tester.tap(control('Join'));
  await settle(tester);
  return host;
}
