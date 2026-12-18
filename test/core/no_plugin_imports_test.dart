import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
      'lib/core contains no package imports except crypto and no flutter/plugin imports',
      () {
    final dir = Directory('lib/core');
    expect(dir.existsSync(), isTrue, reason: 'lib/core must exist');
    final files = dir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    expect(files, isNotEmpty);

    final importRe = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''');
    final offending = <String>[];
    for (final file in files) {
      for (final line in file.readAsLinesSync()) {
        final uri = importRe.firstMatch(line)?.group(1);
        if (uri == null) continue;
        final allowed = uri.startsWith('dart:') && uri != 'dart:ui' ||
            uri.startsWith('package:crypto/') ||
            uri.startsWith('package:blue_chat/core/') ||
            !uri.contains(':');
        if (!allowed) offending.add('${file.path}: $uri');
      }
    }
    expect(offending, isEmpty);
  });
}
