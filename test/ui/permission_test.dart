import 'package:blue_chat/ui/widgets/pulse_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_services.dart';

const _message = 'Blue needs Bluetooth to find people nearby.';

void main() {
  testWidgets('denied permission shows the message and a single Allow',
      (tester) async {
    final world = TestWorld(permitted: false);
    await pumpBlue(tester, world);

    expect(find.text(_message), findsOneWidget);
    expect(find.text('Allow'), findsOneWidget);
    // ButtonStyleButton is abstract, so match any subtype (TextButton, the
    // M3 IconButton, ...): exactly one action on screen.
    expect(
      find.byWidgetPredicate((w) => w is ButtonStyleButton),
      findsOneWidget,
    );
    expect(world.me.activeDiscoveries, 0);
    expect(find.byType(PulseField), findsNothing);
    expect(find.text('No rooms nearby yet'), findsNothing);
  });

  testWidgets('Allow requests permission and then scans', (tester) async {
    final world = TestWorld(permitted: false);
    await pumpBlue(tester, world);
    await tester.tap(find.text('Allow'));
    await settle(tester);

    expect(world.gate.requests, 1);
    expect(find.text(_message), findsNothing);
    expect(world.me.activeDiscoveries, 1);
    expect(find.text('No rooms nearby yet'), findsOneWidget);
  });

  testWidgets('if still denied, the message stays', (tester) async {
    final world = TestWorld(permitted: false);
    world.gate.grantOnRequest = false;
    await pumpBlue(tester, world);
    await tester.tap(find.text('Allow'));
    await settle(tester);
    expect(world.gate.requests, 1);
    expect(find.text(_message), findsOneWidget);
    expect(world.me.activeDiscoveries, 0);
  });
}
