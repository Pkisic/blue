import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_harness.dart';

Finder dotsIn(String endpointId) => find.descendant(
      of: find.byKey(Key('room-$endpointId')),
      matching: find.byKey(const Key('member-dot')),
    );

void main() {
  testWidgets('home lists nearby rooms as wide names with one dot per member',
      (tester) async {
    final h = UiHarness();
    final h1 = h.network.peer('h1');
    await h1.advertise('Kafa', members: 3);
    await h.network.peer('h2').advertise('Studio');
    await h.pumpApp(tester);

    expect(find.text('Kafa'), findsOneWidget);
    expect(find.text('Studio'), findsOneWidget);
    expect(isWide(tester.widget<Text>(find.text('Kafa')).style), isTrue);
    expect(dotsIn('h1'), findsNWidgets(3));
    expect(dotsIn('h2'), findsNWidgets(1));
    expect(find.text('No rooms nearby yet'), findsNothing);
    expect(find.byType(AppBar), findsNothing);

    // A re-advertised room updates its dots in place.
    await h1.advertise('Kafa', members: 4);
    await settle(tester);
    expect(find.text('Kafa'), findsOneWidget);
    expect(dotsIn('h1'), findsNWidgets(4));
  });

  testWidgets('home shows "No rooms nearby yet" when nothing is found',
      (tester) async {
    final h = UiHarness();
    await h.pumpApp(tester);

    expect(find.text('No rooms nearby yet'), findsOneWidget);
    expect(find.byKey(const Key('create-room')), findsOneWidget);
    expect(find.bySemanticsLabel('Create room'), findsOneWidget);
  });

  testWidgets('home scans while visible and the pulse is animated',
      (tester) async {
    final h = UiHarness();
    await h.pumpApp(tester);

    expect(h.me.isDiscovering, isTrue);
    expect(find.byKey(const Key('pulse-animated')), findsOneWidget);
    expect(find.byKey(const Key('pulse-static')), findsNothing);
  });

  testWidgets('with reduced motion the pulse is a static set of rings',
      (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final h = UiHarness();
    await h.pumpApp(tester);

    expect(find.byKey(const Key('pulse-static')), findsOneWidget);
    expect(find.byKey(const Key('pulse-animated')), findsNothing);
  });

  testWidgets(
      'home stops scanning (no pulse) while a chat is open and resumes on return',
      (tester) async {
    final h = UiHarness();
    await h.pumpApp(tester);
    expect(h.me.isDiscovering, isTrue);

    await h.createRoom(tester);
    expect(find.byKey(const Key('chat-screen')), findsOneWidget);
    expect(h.me.isDiscovering, isFalse);
    expect(find.byKey(const Key('pulse-animated')), findsNothing);
    expect(find.byKey(const Key('pulse-static')), findsNothing);

    await tester.tap(find.byKey(const Key('leave')));
    await settle(tester);
    expect(find.byKey(const Key('chat-screen')), findsNothing);
    expect(h.me.isDiscovering, isTrue);
    expect(find.byKey(const Key('pulse-animated')), findsOneWidget);
  });
}
