import 'package:blue_chat/ui/theme.dart';
import 'package:blue_chat/ui/widgets/round_button.dart';
import 'package:blue_chat/ui/widgets/signal_line.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_harness.dart';

Finder dotsInChat() => find.descendant(
      of: find.byKey(const Key('chat-screen')),
      matching: find.byKey(const Key('member-dot')),
    );

RoundButton sendButton(WidgetTester tester) =>
    tester.widget<RoundButton>(find.byKey(const Key('send')));

void main() {
  testWidgets('chat shows the wide room name and member dots, no app bar',
      (tester) async {
    final h = UiHarness();
    await h.pumpApp(tester);
    await h.createRoom(tester, roomName: 'Kafa');

    expect(find.byType(AppBar), findsNothing);
    expect(isWide(tester.widget<Text>(find.text('Kafa')).style), isTrue);
    expect(dotsInChat(), findsNWidgets(1));

    await h.joinMyRoom(tester);
    expect(dotsInChat(), findsNWidgets(2));
  });

  testWidgets('the signal line is a steady 1 dp Cobalt line when connected',
      (tester) async {
    final h = UiHarness();
    await h.pumpApp(tester);
    await h.createRoom(tester);

    final solid = find.byKey(const Key('signal-solid'));
    expect(solid, findsOneWidget);
    expect(tester.widget<Container>(solid).color, BlueColors.light.cobalt);
    expect(tester.getSize(solid).height, 1);
    expect(find.byKey(const Key('signal-dashed')), findsNothing);
    expect(find.text('Reconnecting'), findsNothing);
  });

  testWidgets(
      'when disconnected the line is dashed Fault with "Reconnecting", send is off, and it reconnects',
      (tester) async {
    final h = UiHarness();
    await h.hostRoom('Kafa', password: 'right');
    await h.pumpApp(tester);
    await h.joinRoom(tester, password: 'right');
    expect(find.byKey(const Key('signal-solid')), findsOneWidget);

    h.network.dropConnection('me');
    await settle(tester, 2);

    final dashed = find.byKey(const Key('signal-dashed'));
    expect(dashed, findsOneWidget);
    final painter = tester.widget<CustomPaint>(dashed).painter!;
    expect((painter as DashedLinePainter).color, BlueColors.light.fault);
    expect(find.text('Reconnecting'), findsOneWidget);
    expect(find.byKey(const Key('signal-solid')), findsNothing);

    await tester.enterText(find.byKey(const Key('message-input')), 'hello');
    await settle(tester, 2);
    expect(sendButton(tester).onPressed, isNull);

    // The session retries the join with the same password.
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
    expect(find.byKey(const Key('signal-solid')), findsOneWidget);
    expect(find.text('Reconnecting'), findsNothing);
    expect(sendButton(tester).onPressed, isNotNull);
  });

  testWidgets(
      'own messages are Cobalt on the right; others are Haze on the left with the name only when the sender changes',
      (tester) async {
    usePhoneView(tester);
    final h = UiHarness();
    await h.pumpApp(tester);
    await h.createRoom(tester);
    final ben = await h.joinMyRoom(tester);

    await ben.send('hi, where are you?');
    await ben.send('still here');
    await settle(tester);
    await tester.enterText(
        find.byKey(const Key('message-input')), 'by the window');
    await settle(tester, 2);
    await tester.tap(find.byKey(const Key('send')));
    await settle(tester);
    await ben.send('ok');
    await settle(tester);

    final mid = tester.getSize(find.byType(Scaffold)).width / 2;
    expect(bubbleColor(tester, 'by the window'), BlueColors.light.cobalt);
    expect(tester.getCenter(bubbleWith('by the window')).dx, greaterThan(mid));
    expect(tester.widget<Text>(find.text('by the window')).style?.color,
        BlueColors.light.onCobalt);
    for (final text in ['hi, where are you?', 'still here', 'ok']) {
      expect(bubbleColor(tester, text), BlueColors.light.haze);
      expect(tester.getCenter(bubbleWith(text)).dx, lessThan(mid));
    }
    // "Ben" above the first message and again after my message only.
    expect(find.text('Ben'), findsNWidgets(2));
    expect(find.text('Ana'), findsNothing);
    expect(find.byKey(const Key('message-input')), findsOneWidget);
    expect(
        tester
            .widget<EditableText>(find.descendant(
                of: find.byKey(const Key('message-input')),
                matching: find.byType(EditableText)))
            .controller
            .text,
        isEmpty);
  });

  testWidgets('chat shows "Ben joined" and "Ben left" system lines',
      (tester) async {
    final h = UiHarness();
    await h.pumpApp(tester);
    await h.createRoom(tester);

    final ben = await h.joinMyRoom(tester);
    expect(find.text('Ben joined'), findsOneWidget);
    final style = tester.widget<Text>(find.text('Ben joined')).style!;
    expect(style.fontSize, BlueType.small);
    expect(style.color, BlueColors.light.inkMuted);

    await ben.leave();
    await settle(tester);
    expect(find.text('Ben left'), findsOneWidget);
    expect(dotsInChat(), findsNWidgets(1));
  });

  testWidgets('send is disabled while the input is empty', (tester) async {
    final h = UiHarness();
    await h.pumpApp(tester);
    await h.createRoom(tester);

    expect(sendButton(tester).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('message-input')), '   ');
    await settle(tester, 2);
    expect(sendButton(tester).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('message-input')), 'hey');
    await settle(tester, 2);
    expect(sendButton(tester).onPressed, isNotNull);
  });

  testWidgets('the leave control leaves the room and returns home',
      (tester) async {
    final h = UiHarness();
    final host = await h.hostRoom('Kafa', password: 'right');
    await h.pumpApp(tester);
    await h.joinRoom(tester, password: 'right');
    expect(host.memberNames, ['Ana']);

    await tester.tap(find.byKey(const Key('leave')));
    await settle(tester);

    expect(find.byKey(const Key('chat-screen')), findsNothing);
    expect(find.byKey(const Key('room-host')), findsOneWidget);
    expect(host.memberNames, isEmpty);
  });
}
