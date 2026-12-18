import 'package:blue_chat/ui/chat/chat_screen.dart';
import 'package:blue_chat/ui/home_screen.dart';
import 'package:blue_chat/ui/name_screen.dart';
import 'package:blue_chat/ui/widgets/round_control.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_services.dart';

void main() {
  testWidgets('first launch shows only a single wide name input',
      (tester) async {
    final world = TestWorld(name: null);
    await pumpBlue(tester, world);

    expect(find.byType(NameScreen), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(fieldWithHint('Your name'), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byType(RoundControl), findsNothing);
    expect(find.byType(HomeScreen), findsNothing);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.style!.fontVariations,
        contains(const FontVariation('wdth', 125)));
  });

  testWidgets('the round confirm appears once a name is typed',
      (tester) async {
    final world = TestWorld(name: null);
    await pumpBlue(tester, world);

    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(control('Continue'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Ana');
    await tester.pump();
    expect(control('Continue'), findsOneWidget);
  });

  testWidgets('confirming saves the name and the next launch skips the screen',
      (tester) async {
    final world = TestWorld(name: null);
    await pumpBlue(tester, world);
    await tester.enterText(find.byType(TextField), '  Ana ');
    await tester.pump();
    await tester.tap(control('Continue'));
    await settle(tester);

    expect(world.names.name, 'Ana');
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(NameScreen), findsNothing);

    final again = TestWorld(name: 'Ana');
    await pumpBlue(tester, again);
    expect(find.byType(NameScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('long-pressing your own dot in a room edits your name',
      (tester) async {
    final world = TestWorld(name: 'Ana');
    await joinKafa(tester, world);
    expect(find.byType(ChatScreen), findsOneWidget);

    await tester.longPress(find.bySemanticsLabel('Your name'));
    await settle(tester);
    final field = fieldWithHint('Your name');
    expect(field, findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, 'Ana');

    await tester.enterText(field, 'Anna');
    await tester.pump();
    await tester.tap(control('Save name'));
    await settle(tester);
    expect(world.names.name, 'Anna');
    expect(fieldWithHint('Your name'), findsNothing);
  });
}
