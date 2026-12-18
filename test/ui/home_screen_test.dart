import 'package:blue_chat/core/room_client.dart';
import 'package:blue_chat/ui/chat/chat_screen.dart';
import 'package:blue_chat/ui/home_screen.dart';
import 'package:blue_chat/ui/theme.dart';
import 'package:blue_chat/ui/widgets/member_dots.dart';
import 'package:blue_chat/ui/widgets/pulse_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_services.dart';

MemberDots _dotsFor(WidgetTester tester, String room) {
  final row = find.ancestor(
    of: find.text(room),
    matching: find.byKey(ValueKey('room-row-$room')),
  );
  return tester.widget<MemberDots>(
      find.descendant(of: row, matching: find.byType(MemberDots)));
}

void main() {
  testWidgets('home scans while visible and lists rooms with a dot per member',
      (tester) async {
    final world = TestWorld();
    await world.hostRoom(roomName: 'Kafa', hostName: 'Hana');
    await world.hostRoom(endpointId: 'host2', roomName: 'Studio');
    final ben = RoomClient(world.network.peer('ben'));
    final kafa =
        await ben.discoverRooms().firstWhere((r) => r.roomName == 'Kafa');
    await ben.join(kafa, name: 'Ben', password: 'pw');

    await pumpBlue(tester, world);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(world.me.activeDiscoveries, 1);
    expect(find.text('Kafa'), findsOneWidget);
    expect(find.text('Studio'), findsOneWidget);
    expect(_dotsFor(tester, 'Kafa').count, 2);
    expect(_dotsFor(tester, 'Studio').count, 1);
    final name = tester.widget<Text>(find.text('Kafa'));
    expect(name.style!.fontVariations,
        contains(const FontVariation('wdth', BlueType.nameWidth)));
    expect(find.text('No rooms nearby yet'), findsNothing);

    // Member count updates live.
    final cid = RoomClient(world.network.peer('cid'));
    await cid.join(kafa, name: 'Cid', password: 'pw');
    await settle(tester);
    expect(_dotsFor(tester, 'Kafa').count, 3);
    expect(find.text('Kafa'), findsOneWidget);
  });

  testWidgets('home shows "No rooms nearby yet" when nothing is found',
      (tester) async {
    final world = TestWorld();
    await pumpBlue(tester, world);
    expect(find.text('No rooms nearby yet'), findsOneWidget);
    expect(find.bySemanticsLabel('Create room'), findsOneWidget);
  });

  testWidgets('the pulse animates while scanning', (tester) async {
    final world = TestWorld();
    await pumpBlue(tester, world);
    final pulse = tester.widget<PulseField>(find.byType(PulseField));
    expect(pulse.running, isTrue);
    expect(tester.binding.hasScheduledFrame, isTrue);
    final rect = tester.getRect(find.byType(PulseField));
    final screen = tester.getRect(find.byType(HomeScreen));
    expect(rect.bottom, screen.bottom);
  });

  testWidgets('with reduced motion the pulse is static rings', (tester) async {
    setAccessibility(tester, disableAnimations: true);
    final world = TestWorld();
    await pumpBlue(tester, world);
    expect(find.byType(PulseField), findsOneWidget);
    expect(tester.widget<PulseField>(find.byType(PulseField)).running, isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('home stops scanning in a room and resumes after leaving',
      (tester) async {
    final world = TestWorld();
    await joinKafa(tester, world);
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(world.me.activeDiscoveries, 0);

    await tester.tap(find.bySemanticsLabel('Leave room'));
    await settle(tester);
    expect(find.byType(ChatScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(world.me.activeDiscoveries, 1);
    expect(tester.widget<PulseField>(find.byType(PulseField)).running, isTrue);
  });

  testWidgets('home stops scanning when the app is paused', (tester) async {
    final world = TestWorld();
    await pumpBlue(tester, world);
    expect(world.me.activeDiscoveries, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await settle(tester);
    expect(world.me.activeDiscoveries, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(world.me.activeDiscoveries, 1);
  });
}
