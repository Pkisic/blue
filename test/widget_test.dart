import 'package:blue_chat/ui/name_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_services.dart';

void main() {
  testWidgets('the app runs on fakes only and starts on the name screen',
      (tester) async {
    final world = TestWorld(name: null);
    await pumpBlue(tester, world);
    expect(find.byType(NameScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
