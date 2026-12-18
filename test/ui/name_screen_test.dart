import 'package:blue_chat/ui/widgets/round_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_harness.dart';

void main() {
  testWidgets(
      'first launch shows only a wide name input; confirm appears once a name is typed',
      (tester) async {
    final h = UiHarness(name: null);
    await h.pumpApp(tester);

    expect(find.byType(TextField), findsOneWidget);
    expect(find.byKey(const Key('name-input')), findsOneWidget);
    expect(find.byType(RoundButton), findsNothing);
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('No rooms nearby yet'), findsNothing);
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(isWide(field.style), isTrue);

    await tester.enterText(find.byKey(const Key('name-input')), '   ');
    await settle(tester);
    expect(find.byType(RoundButton), findsNothing);

    await tester.enterText(find.byKey(const Key('name-input')), 'Ana');
    await settle(tester);
    expect(find.byKey(const Key('name-confirm')), findsOneWidget);
    expect(find.bySemanticsLabel('Continue'), findsOneWidget);
  });

  testWidgets('confirming a name saves it and opens home', (tester) async {
    final h = UiHarness(name: null);
    await h.pumpApp(tester);

    await tester.enterText(find.byKey(const Key('name-input')), ' Ana ');
    await settle(tester);
    await tester.tap(find.byKey(const Key('name-confirm')));
    await settle(tester);

    expect(h.names.saved, ['Ana']);
    expect(find.byKey(const Key('name-input')), findsNothing);
    expect(find.text('No rooms nearby yet'), findsOneWidget);
  });

  testWidgets('a saved name skips the name screen', (tester) async {
    final h = UiHarness(name: 'Ana');
    await h.pumpApp(tester);

    expect(find.byKey(const Key('name-input')), findsNothing);
    expect(find.text('No rooms nearby yet'), findsOneWidget);
  });

  testWidgets('long-press on your own member dot in a room edits your name',
      (tester) async {
    final h = UiHarness(name: 'Ana');
    await h.pumpApp(tester);
    await h.createRoom(tester);

    await tester.longPress(find.byKey(const Key('own-dot')));
    await settle(tester);
    final input = find.byKey(const Key('rename-input'));
    expect(input, findsOneWidget);
    expect(
        find.descendant(of: input, matching: find.text('Ana')), findsOneWidget);

    await tester.enterText(input, 'Anna');
    await settle(tester);
    await tester.tap(find.byKey(const Key('rename-confirm')));
    await settle(tester);

    expect(h.names.name, 'Anna');
    expect(find.byKey(const Key('rename-input')), findsNothing);
  });
}
