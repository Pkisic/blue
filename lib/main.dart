import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'platform/name_store.dart';
import 'platform/nearby_transport.dart';
import 'platform/permission_gate.dart';
import 'ui/app.dart';

void main() {
  LicenseRegistry.addLicense(() async* {
    final ofl = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Martian Grotesk'], ofl);
  });
  final names = CachedNameStore(FileNameStore());
  runApp(BlueApp(
    transport: NearbyTransport(localName: () => names.current ?? 'Blue'),
    nameStore: names,
    permissions: PermissionHandlerGate(),
  ));
}
