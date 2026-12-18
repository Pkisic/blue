import 'package:blue_chat/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_harness.dart';

Color? lineColor(WidgetTester tester, Key input) => tester
    .widget<Container>(find.descendant(
      of: find.byKey(input),
      matching: find.byKey(const Key('input-line')),
    ))
    .color;

double shakeX(WidgetTester tester) => tester
    .widget<Transform>(find.byKey(const Key('shake')))
    .transform
    .getTranslation()
    .x;

void main() {
  testWidgets('tapping a room expands an inline password field under that row',
      (tester) async {
    final h = UiHarness();
    await h.hostRoom('Kafa');
    await h.network.peer('h2').advertise('Studio');
    await h.pumpApp(tester);
    expect(find.byKey(const Key('join-password')), findsNothing);

    await tester.tap(find.byKey(const Key('room-host')));
    await settle(tester);

    final field = find.byKey(const Key('join-password'));
    expect(field, findsOneWidget);
    expect(find.descendant(of: field, matching: find.text('Password')),
        findsOneWidget);
    // Under the Kafa row and above the next room; still on home.
    final kafa = tester.getBottomLeft(find.text('Kafa'));
    expect(tester.getTopLeft(field).dy, greaterThanOrEqualTo(kafa.dy));
    expect(tester.getTopLeft(find.text('Studio')).dy,
        greaterThan(tester.getBottomLeft(field).dy));
    expect(find.byKey(const Key('join-confirm')), findsOneWidget);
    expect(find.byKey(const Key('chat-screen')), findsNothing);
  });

  testWidgets(
      'wrong password shakes once, turns the line Fault, shows "Wrong password" and allows a retry in place',
      (tester) async {
    final h = UiHarness();
    await h.hostRoom('Kafa', password: 'right');
    await h.pumpApp(tester);
    await tester.tap(find.byKey(const Key('room-host')));
    await settle(tester);
    expect(lineColor(tester, const Key('join-password')),
        isNot(BlueColors.light.fault));

    await tester.enterText(find.byKey(const Key('join-password')), 'wrong');
    await tester.tap(find.byKey(const Key('join-confirm')));
    var maxShake = 0.0;
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      maxShake =
          [maxShake, shakeX(tester).abs()].reduce((a, b) => a > b ? a : b);
    }
    expect(maxShake, greaterThan(1));
    expect(shakeX(tester), 0);
    await settle(tester);
    expect(shakeX(tester), 0, reason: 'shakes only once');

    expect(find.text('Wrong password'), findsOneWidget);
    expect(
        lineColor(tester, const Key('join-password')), BlueColors.light.fault);
    expect(find.byKey(const Key('chat-screen')), findsNothing);
    expect(find.byKey(const Key('join-password')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('join-password')), 'right');
    await tester.tap(find.byKey(const Key('join-confirm')));
    await settle(tester);
    expect(find.byKey(const Key('chat-screen')), findsOneWidget);
  });

  testWidgets('the right password opens the chat screen', (tester) async {
    final h = UiHarness();
    final host = await h.hostRoom('Kafa', password: 'right');
    await h.pumpApp(tester);

    await h.joinRoom(tester, password: 'right');

    expect(find.byKey(const Key('chat-screen')), findsOneWidget);
    expect(find.text('Kafa'), findsOneWidget);
    expect(host.memberNames, ['Ana']);
    expect(find.text('Ana joined'), findsOneWidget);
  });
}
