import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_harness.dart';

void expectTarget(WidgetTester tester, Finder f) {
  final size = tester.getSize(f);
  expect(size.width, greaterThanOrEqualTo(48));
  expect(size.height, greaterThanOrEqualTo(48));
}

void main() {
  testWidgets(
      'icon controls are labelled "Create room", "Send", "Leave room" with 48 dp targets',
      (tester) async {
    final handle = tester.ensureSemantics();
    usePhoneView(tester);
    final h = UiHarness();
    await h.pumpApp(tester);

    expect(find.bySemanticsLabel('Create room'), findsOneWidget);
    expectTarget(tester, find.byKey(const Key('create-room')));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    await h.createRoom(tester);
    await h.joinMyRoom(tester);
    expect(find.bySemanticsLabel('Send'), findsOneWidget);
    expect(find.bySemanticsLabel('Leave room'), findsOneWidget);
    expectTarget(tester, find.byKey(const Key('send')));
    expectTarget(tester, find.byKey(const Key('leave')));
    expectTarget(tester, find.byKey(const Key('own-dot')));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  group('text at 200% does not overflow', () {
    Future<void> big(WidgetTester tester) async {
      usePhoneView(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
    }

    testWidgets('name screen', (tester) async {
      await big(tester);
      final h = UiHarness(name: null);
      await h.pumpApp(tester);
      expect(
          MediaQuery.of(tester.element(find.byKey(const Key('name-input'))))
              .textScaler
              .scale(10),
          20);
      await tester.enterText(
          find.byKey(const Key('name-input')), 'Anastasia Konstantinopoulou');
      await settle(tester);
    });

    testWidgets('permission screen', (tester) async {
      await big(tester);
      final h = UiHarness(granted: false);
      await h.pumpApp(tester);
      expect(find.text('Allow'), findsOneWidget);
    });

    testWidgets('home with rooms, join field and create form', (tester) async {
      await big(tester);
      final h = UiHarness();
      await h.hostRoom('Kafa');
      for (var i = 0; i < 6; i++) {
        await h.network
            .peer('r$i')
            .advertise('Studio of the very long room name $i', members: 9);
      }
      await h.pumpApp(tester);
      await tester.tap(find.byKey(const Key('room-host')));
      await settle(tester);
      await tester.enterText(find.byKey(const Key('join-password')), 'wrong');
      await tester.tap(find.byKey(const Key('join-confirm')));
      await settle(tester);
      expect(find.text('Wrong password'), findsOneWidget);
      await tester.tap(find.byKey(const Key('create-room')));
      await settle(tester);
      expect(find.byKey(const Key('create-name')), findsOneWidget);
    });

    testWidgets('empty home', (tester) async {
      await big(tester);
      final h = UiHarness();
      await h.pumpApp(tester);
      expect(find.text('No rooms nearby yet'), findsOneWidget);
    });

    testWidgets('chat with messages, connected and reconnecting',
        (tester) async {
      await big(tester);
      final h = UiHarness();
      await h.hostRoom('A rather long room name for a chat', password: 'right');
      await h.pumpApp(tester);
      await h.joinRoom(tester, password: 'right');
      await tester.enterText(find.byKey(const Key('message-input')),
          'a long message that wraps over several lines at this size');
      await settle(tester, 2);
      await tester.tap(find.byKey(const Key('send')));
      await settle(tester);
      await tester.longPress(find.byKey(const Key('own-dot')));
      await settle(tester);
      h.network.dropConnection('me');
      await settle(tester);
      expect(find.text('Reconnecting'), findsOneWidget);
    });
  });
}
