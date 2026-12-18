import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Iterable<File> _dartFiles(String dir) => Directory(dir)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'));

void main() {
  test('docs/DESIGN.md holds the design: colour table and motion', () {
    final design = File('docs/DESIGN.md');
    expect(design.existsSync(), isTrue);
    final text = design.readAsStringSync();
    expect(text,
        contains('| Fog | `#E6EBEF` | the field: home and chat background |'));
    expect(text, contains('| Fault | `#D63B3B` |'));
    expect(text, contains('## Motion'));
    expect(text, contains('Three rings, 2.4 s, ease-out, opacity 0.25 → 0.'));
    expect(text, contains('## Quality floor'));
  });

  test('no hard-coded colours or font sizes in lib outside lib/ui/theme.dart',
      () {
    final banned =
        RegExp(r'Color\(0x|(?<![A-Za-z])Colors\.|Color\.from|fontSize\s*:');
    final offending = <String>[];
    for (final f in _dartFiles('lib')) {
      if (f.path.replaceAll('\\', '/') == 'lib/ui/theme.dart') continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (banned.hasMatch(lines[i])) offending.add('${f.path}:${i + 1}');
      }
    }
    expect(offending, isEmpty);
  });

  test('lib/ui never imports plugins', () {
    const plugins = [
      'nearby_connections',
      'permission_handler',
      'path_provider',
      'image_picker',
      'flutter_blue_plus',
    ];
    final offending = <String>[];
    for (final f in _dartFiles('lib/ui')) {
      final text = f.readAsStringSync();
      for (final p in plugins) {
        if (text.contains('package:$p/')) offending.add('${f.path}: $p');
      }
    }
    expect(offending, isEmpty);
  });

  test('Martian Grotesk variable font and its OFL licence are bundled', () {
    final font = File('assets/fonts/MartianGrotesk-VF.ttf');
    expect(font.existsSync(), isTrue);
    expect(font.lengthSync(), greaterThan(100000));
    final ofl = File('assets/fonts/OFL.txt');
    expect(ofl.existsSync(), isTrue);
    expect(ofl.readAsStringSync(), contains('SIL Open Font License'));

    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('family: MartianGrotesk'));
    expect(pubspec, contains('asset: assets/fonts/MartianGrotesk-VF.ttf'));
    expect(pubspec, contains('assets/fonts/OFL.txt'));
    expect(pubspec, isNot(contains('google_fonts')));
    for (final f in _dartFiles('lib')) {
      expect(f.readAsStringSync(), isNot(contains('fonts.googleapis')));
    }
  });

  test('the demo home page, search_screen.dart and blues_screen.dart are gone',
      () {
    expect(File('lib/search_screen.dart').existsSync(), isFalse);
    expect(File('lib/blues_screen.dart').existsSync(), isFalse);
    for (final f in _dartFiles('lib')) {
      final text = f.readAsStringSync();
      expect(text, isNot(contains('MyHomePage')), reason: f.path);
      expect(text, isNot(contains('Flutter Demo')), reason: f.path);
    }
  });

  test('flutter_blue_plus is gone and permission_handler is kept', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, isNot(contains('flutter_blue_plus')));
    expect(File('pubspec.lock').readAsStringSync(),
        isNot(contains('flutter_blue_plus')));
    expect(pubspec, contains('permission_handler:'));
    for (final f in _dartFiles('lib')) {
      expect(f.readAsStringSync(), isNot(contains('flutter_blue_plus')),
          reason: f.path);
    }
  });
}
