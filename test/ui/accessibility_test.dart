import 'package:blue_chat/ui/chat/chat_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_services.dart';

void main() {
  testWidgets('home controls are labelled and meet 48 dp targets',
      (tester) async {
    final handle = tester.ensureSemantics();
    final world = TestWorld();
    await world.hostRoom(roomName: 'Kafa');
    await pumpBlue(tester, world);
    expect(find.bySemanticsLabel('Create room'), findsOneWidget);
    expect(
        tester.getSize(control('Create room')).width, greaterThanOrEqualTo(48));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('chat controls are labelled and meet 48 dp targets',
      (tester) async {
    final handle = tester.ensureSemantics();
    final world = TestWorld();
    await joinKafa(tester, world);
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.bySemanticsLabel('Send'), findsOneWidget);
    expect(find.bySemanticsLabel('Leave room'), findsOneWidget);
    for (final label in ['Send', 'Leave room']) {
      final size = tester.getSize(control(label));
      expect(size.width, greaterThanOrEqualTo(48), reason: label);
      expect(size.height, greaterThanOrEqualTo(48), reason: label);
    }
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  group('text at 200% does not overflow', () {
    testWidgets('name screen', (tester) async {
      usePhoneSize(tester);
      setAccessibility(tester, textScale: 2.0);
      final world = TestWorld(name: null);
      await pumpBlue(tester, world);
      await tester.enterText(find.byType(TextField), 'Anastasia Wilhelmina');
      await settle(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('home, join with error, and create', (tester) async {
      usePhoneSize(tester);
      setAccessibility(tester, textScale: 2.0);
      final world = TestWorld();
      await world.hostRoom(roomName: 'Kafa by the long window');
      await world.hostRoom(endpointId: 'h2', roomName: 'Studio');
      await pumpBlue(tester, world);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Kafa by the long window'));
      await settle(tester);
      await tester.enterText(fieldWithHint('Password'), 'nope');
      await tester.tap(control('Join'));
      await settle(tester);
      expect(find.text('Wrong password'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(control('Create room'));
      await tester.tap(control('Create room'));
      await settle(tester);
      expect(fieldWithHint('Room name'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty home and permission', (tester) async {
      usePhoneSize(tester);
      setAccessibility(tester, textScale: 2.0);
      await pumpBlue(tester, TestWorld());
      expect(tester.takeException(), isNull);
      await pumpBlue(tester, TestWorld(permitted: false));
      expect(find.text('Allow'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('chat with messages and disconnected', (tester) async {
      usePhoneSize(tester);
      setAccessibility(tester, textScale: 2.0);
      final world = TestWorld();
      final host = await joinKafa(tester, world, hostName: 'Bartholomew');
      await host.send('hi, where are you? this is a longer message to wrap');
      await settle(tester);
      await tester.enterText(fieldWithHint('Message'), 'by the window');
      await tester.pump();
      await tester.tap(control('Send'));
      await settle(tester);
      world.network.dropConnection('host');
      await settle(tester);
      expect(find.text('Reconnecting'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
