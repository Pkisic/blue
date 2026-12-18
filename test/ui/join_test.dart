import 'package:blue_chat/ui/chat/chat_screen.dart';
import 'package:blue_chat/ui/home_screen.dart';
import 'package:blue_chat/ui/theme.dart';
import 'package:blue_chat/ui/widgets/shake.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_services.dart';

void main() {
  testWidgets('tapping a room expands a password field under that row',
      (tester) async {
    final world = TestWorld();
    await world.hostRoom(roomName: 'Kafa');
    await world.hostRoom(endpointId: 'host2', roomName: 'Studio');
    await pumpBlue(tester, world);
    expect(fieldWithHint('Password'), findsNothing);

    await tester.tap(find.text('Kafa'));
    await settle(tester);

    final field = fieldWithHint('Password');
    expect(field, findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Studio'), findsOneWidget);
    final kafaRow = find.byKey(const ValueKey('room-row-Kafa'));
    final studioRow = find.byKey(const ValueKey('room-row-Studio'));
    final fieldTop = tester.getTopLeft(field).dy;
    final rowTop = tester.getTopLeft(find.text('Kafa')).dy;
    final studioTop = tester.getTopLeft(find.text('Studio')).dy;
    expect(fieldTop, greaterThan(rowTop));
    expect(fieldTop, lessThan(studioTop));
    expect(kafaRow, findsOneWidget);
    expect(find.descendant(of: studioRow, matching: field), findsNothing);
  });

  testWidgets(
      'wrong password shakes once, turns the line Fault and allows retry',
      (tester) async {
    final world = TestWorld();
    await world.hostRoom(roomName: 'Kafa', password: 'pw');
    await pumpBlue(tester, world);
    await tester.tap(find.text('Kafa'));
    await settle(tester);

    await tester.enterText(fieldWithHint('Password'), 'nope');
    await tester.tap(control('Join'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Wrong password'), findsOneWidget);
    expect(tester.widget<Shake>(find.byType(Shake)).trigger, 1);
    final transforms = tester
        .widgetList<Transform>(find.descendant(
            of: find.byType(Shake), matching: find.byType(Transform)))
        .map((t) => t.transform.getTranslation().x.abs());
    expect(transforms.any((x) => x > 0), isTrue,
        reason: 'the field moves while shaking');
    await settle(tester);
    final settled = tester
        .widgetList<Transform>(find.descendant(
            of: find.byType(Shake), matching: find.byType(Transform)))
        .map((t) => t.transform.getTranslation().x.abs());
    expect(settled.every((x) => x == 0), isTrue, reason: 'one cycle only');

    final field = tester.widget<TextField>(fieldWithHint('Password'));
    expect(field.decoration!.enabledBorder!.borderSide.color,
        BlueColors.light.fault);
    expect(find.byType(ChatScreen), findsNothing);

    await tester.enterText(fieldWithHint('Password'), 'pw');
    await tester.pump();
    expect(find.text('Wrong password'), findsNothing);
    await tester.tap(control('Join'));
    await settle(tester);
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets('the right password opens the chat screen', (tester) async {
    final world = TestWorld();
    final host = await joinKafa(tester, world);
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(host.memberNames, ['Ana']);
  });
}
