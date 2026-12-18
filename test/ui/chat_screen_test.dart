import 'package:blue_chat/core/room_client.dart';
import 'package:blue_chat/core/room_host.dart';
import 'package:blue_chat/ui/chat/chat_screen.dart';
import 'package:blue_chat/ui/home_screen.dart';
import 'package:blue_chat/ui/theme.dart';
import 'package:blue_chat/ui/widgets/member_dots.dart';
import 'package:blue_chat/ui/widgets/round_control.dart';
import 'package:blue_chat/ui/widgets/signal_line.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_services.dart';

SignalLinePainter _signal(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(find.descendant(
      of: find.byType(SignalLine), matching: find.byType(CustomPaint)));
  return paint.painter! as SignalLinePainter;
}

BoxDecoration _bubble(WidgetTester tester, String text) {
  final box = tester.widget<DecoratedBox>(find
      .ancestor(of: find.text(text), matching: find.byType(DecoratedBox))
      .first);
  return box.decoration as BoxDecoration;
}

Future<void> _send(WidgetTester tester, String text) async {
  await tester.enterText(fieldWithHint('Message'), text);
  await tester.pump();
  await tester.tap(control('Send'));
  await settle(tester);
}

Future<RoomClient> _benJoins(TestWorld world) async {
  final ben = RoomClient(world.network.peer('ben'));
  final room =
      await ben.discoverRooms().firstWhere((r) => r.roomName == 'Kafa');
  await ben.join(room, name: 'Ben', password: 'pw');
  return ben;
}

void main() {
  testWidgets('chat shows the wide room name and member dots, no app bar',
      (tester) async {
    final world = TestWorld();
    await joinKafa(tester, world);
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    final title = tester.widget<Text>(find.text('Kafa'));
    expect(title.style!.fontVariations,
        contains(const FontVariation('wdth', BlueType.nameWidth)));
    final dots = tester.widget<MemberDots>(find.byType(MemberDots));
    expect(dots.count, 2);
    expect(find.bySemanticsLabel('Leave room'), findsOneWidget);
  });

  testWidgets('signal line is steady Cobalt while connected', (tester) async {
    final world = TestWorld();
    await joinKafa(tester, world);
    final painter = _signal(tester);
    expect(painter.dashed, isFalse);
    expect(painter.color, BlueColors.light.cobalt);
    expect(tester.getSize(find.byType(SignalLine)).height, 1);
    expect(find.text('Reconnecting'), findsNothing);
  });

  testWidgets('signal line is dashed Fault with "Reconnecting" on drop',
      (tester) async {
    final world = TestWorld();
    await joinKafa(tester, world);
    world.network.dropConnection('host');
    await settle(tester);
    final painter = _signal(tester);
    expect(painter.dashed, isTrue);
    expect(painter.color, BlueColors.light.fault);
    expect(find.text('Reconnecting'), findsOneWidget);
  });

  testWidgets('own messages are Cobalt on the right, others Haze on the left',
      (tester) async {
    final world = TestWorld();
    final host = await joinKafa(tester, world);
    await host.send('hi, where are you?');
    await settle(tester);
    await _send(tester, 'by the window');

    final width = tester.getSize(find.byType(ChatScreen)).width;
    expect(tester.getCenter(find.text('by the window')).dx,
        greaterThan(width / 2));
    expect(tester.getCenter(find.text('hi, where are you?')).dx,
        lessThan(width / 2));
    expect(_bubble(tester, 'by the window').color, BlueColors.light.cobalt);
    expect(_bubble(tester, 'hi, where are you?').color, BlueColors.light.haze);
    final mine = tester.widget<Text>(find.text('by the window'));
    expect(mine.style!.color, BlueColors.light.onCobalt);
    expect(mine.style!.fontSize, BlueType.body);
    expect(mine.style!.height, BlueType.messageHeight);
  });

  testWidgets('the sender name shows only when the sender changes',
      (tester) async {
    final world = TestWorld();
    final host = await joinKafa(tester, world, hostName: 'Ben');
    await host.send('hi');
    await host.send('where are you?');
    await settle(tester);
    expect(find.text('Ben'), findsOneWidget);

    await _send(tester, 'by the window');
    expect(find.text('Ana'), findsNothing);
    await host.send('ok');
    await settle(tester);
    expect(find.text('Ben'), findsNWidgets(2));
  });

  testWidgets('"Ben joined" and "Ben left" system lines', (tester) async {
    final world = TestWorld();
    await joinKafa(tester, world);
    final ben = await _benJoins(world);
    await settle(tester);
    expect(find.text('Ben joined'), findsOneWidget);
    expect(tester.widget<MemberDots>(find.byType(MemberDots)).count, 3);
    final line = tester.widget<Text>(find.text('Ben joined'));
    expect(line.style!.fontSize, BlueType.small);
    expect(line.style!.color, BlueColors.light.inkMuted);

    await ben.leave();
    await settle(tester);
    expect(find.text('Ben left'), findsOneWidget);
    expect(tester.widget<MemberDots>(find.byType(MemberDots)).count, 2);
  });

  testWidgets('send is disabled while the input is empty', (tester) async {
    final world = TestWorld();
    await joinKafa(tester, world);
    RoundControl send() => tester.widget<RoundControl>(control('Send'));
    expect(send().onPressed, isNull);
    await tester.enterText(fieldWithHint('Message'), '   ');
    await tester.pump();
    expect(send().onPressed, isNull);
    await tester.enterText(fieldWithHint('Message'), 'hi');
    await tester.pump();
    expect(send().onPressed, isNotNull);
  });

  testWidgets('send is disabled while the room is disconnected',
      (tester) async {
    final world = TestWorld();
    await joinKafa(tester, world);
    await tester.enterText(fieldWithHint('Message'), 'hi');
    await tester.pump();
    world.network.dropConnection('host');
    await settle(tester);
    expect(tester.widget<RoundControl>(control('Send')).onPressed, isNull);
  });

  testWidgets('the leave control leaves the room and returns home',
      (tester) async {
    final world = TestWorld();
    final RoomHost host = await joinKafa(tester, world);
    expect(host.memberNames, ['Ana']);
    await tester.tap(find.bySemanticsLabel('Leave room'));
    await settle(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(ChatScreen), findsNothing);
    expect(host.memberNames, isEmpty);
  });
}
