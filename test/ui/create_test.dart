import 'package:blue_chat/ui/chat/chat_screen.dart';
import 'package:blue_chat/ui/widgets/round_control.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_services.dart';

void main() {
  testWidgets('+ expands into room name and password and creates the room',
      (tester) async {
    final world = TestWorld();
    await pumpBlue(tester, world);
    expect(fieldWithHint('Room name'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Create room'));
    await settle(tester);
    expect(fieldWithHint('Room name'), findsOneWidget);
    expect(fieldWithHint('Password'), findsOneWidget);
    final nameField = tester.widget<TextField>(fieldWithHint('Room name'));
    expect(nameField.style!.fontVariations,
        contains(const FontVariation('wdth', 125)));
    expect(
        tester.widget<RoundControl>(control('Start room')).onPressed, isNull);

    await tester.enterText(fieldWithHint('Room name'), 'Kafa');
    await tester.pump();
    expect(
        tester.widget<RoundControl>(control('Start room')).onPressed, isNull);
    await tester.enterText(fieldWithHint('Password'), 'pw');
    await tester.pump();
    await tester.tap(control('Start room'));
    await settle(tester);

    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.text('Kafa'), findsOneWidget);
    expect(world.network.advertised['me']!.roomName, 'Kafa');
    expect(world.me.activeDiscoveries, 0);
  });

  testWidgets('leaving a created room closes it and returns home',
      (tester) async {
    final world = TestWorld();
    await pumpBlue(tester, world);
    await tester.tap(find.bySemanticsLabel('Create room'));
    await settle(tester);
    await tester.enterText(fieldWithHint('Room name'), 'Kafa');
    await tester.enterText(fieldWithHint('Password'), 'pw');
    await tester.pump();
    await tester.tap(control('Start room'));
    await settle(tester);

    await tester.tap(find.bySemanticsLabel('Leave room'));
    await settle(tester);
    expect(find.byType(ChatScreen), findsNothing);
    expect(world.network.advertised.containsKey('me'), isFalse);
    expect(world.me.activeDiscoveries, 1);
  });
}
