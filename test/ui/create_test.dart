import 'package:blue_chat/ui/widgets/round_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_harness.dart';

void main() {
  testWidgets(
      '+ expands into a wide room name, a password and a round confirm; confirm opens chat as host',
      (tester) async {
    final h = UiHarness();
    await h.pumpApp(tester);
    expect(find.byKey(const Key('create-name')), findsNothing);

    await tester.tap(find.byKey(const Key('create-room')));
    await settle(tester);

    final name = find.byKey(const Key('create-name'));
    final password = find.byKey(const Key('create-password'));
    expect(name, findsOneWidget);
    expect(password, findsOneWidget);
    expect(find.descendant(of: name, matching: find.text('Room name')),
        findsOneWidget);
    expect(find.descendant(of: password, matching: find.text('Password')),
        findsOneWidget);
    expect(
        isWide(tester
            .widget<EditableText>(
                find.descendant(of: name, matching: find.byType(EditableText)))
            .style),
        isTrue);
    expect(tester.getTopLeft(password).dy,
        greaterThan(tester.getTopLeft(name).dy));
    final confirm = find.byKey(const Key('create-confirm'));
    expect(confirm, findsOneWidget);
    expect(tester.widget<RoundButton>(confirm).onPressed, isNull);

    await tester.enterText(name, 'Kafa');
    await tester.enterText(password, 'pw');
    await settle(tester);
    expect(tester.widget<RoundButton>(confirm).onPressed, isNotNull);
    await tester.tap(confirm);
    await settle(tester);

    expect(find.byKey(const Key('chat-screen')), findsOneWidget);
    expect(find.text('Kafa'), findsOneWidget);
    expect(h.network.isAdvertising('me'), isTrue);

    // The room is live: another device can join it with the password.
    await h.joinMyRoom(tester, password: 'pw');
    expect(find.text('Ben joined'), findsOneWidget);
  });
}
