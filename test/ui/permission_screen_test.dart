import 'package:blue_chat/ui/widgets/round_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_harness.dart';

void main() {
  testWidgets(
      'denied Bluetooth shows the one sentence with a single "Allow" action',
      (tester) async {
    final h = UiHarness(granted: false);
    h.gate.grantOnRequest = false;
    await h.pumpApp(tester);

    expect(find.text('Blue needs Bluetooth to find people nearby.'),
        findsOneWidget);
    expect(find.text('Allow'), findsOneWidget);
    expect(
        find.byWidgetPredicate(
            (w) => w is ButtonStyleButton || w is RoundButton),
        findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(h.me.isDiscovering, isFalse);

    await tester.tap(find.text('Allow'));
    await settle(tester);
    expect(h.gate.requests, 1);
    expect(find.text('Blue needs Bluetooth to find people nearby.'),
        findsOneWidget);
  });

  testWidgets('allowing opens home', (tester) async {
    final h = UiHarness(granted: false);
    await h.pumpApp(tester);

    await tester.tap(find.text('Allow'));
    await settle(tester);

    expect(
        find.text('Blue needs Bluetooth to find people nearby.'), findsNothing);
    expect(find.text('No rooms nearby yet'), findsOneWidget);
    expect(h.me.isDiscovering, isTrue);
  });
}
