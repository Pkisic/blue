import 'package:blue_chat/ui/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_name_store.dart';
import 'fakes/fake_permission_gate.dart';
import 'fakes/fake_transport.dart';

void main() {
  testWidgets('a fresh app starts on the name input', (tester) async {
    await tester.pumpWidget(BlueApp(
      transport: FakeNetwork().peer('me'),
      nameStore: FakeNameStore(),
      permissions: FakePermissionGate(),
    ));
    await tester.pump();

    expect(find.byKey(const Key('name-input')), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
  });
}
