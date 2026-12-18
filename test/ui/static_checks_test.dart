import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

Iterable<File> _dartFiles(String dir) => Directory(dir)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'));

void main() {
  test('docs/DESIGN.md holds the design verbatim', () {
    final design = _read('docs/DESIGN.md');
    for (final line in [
      'The look of an instrument, not of an app.',
      '## Review against the generic default',
      '| Fog | `#E6EBEF` | the field: home and chat background |',
      '| Paper | `#F6F8FA` | input surfaces, the join sheet |',
      '| Ink | `#15212C` | all text, icons |',
      '| Cobalt | `#2340FF` | the signal: you, your messages, the pulse, the one primary action |',
      '| Haze | `#D5D9F7` | other people\'s messages |',
      '| Fault | `#D63B3B` | wrong password, lost connection, and nothing else |',
      'Dark theme (follows the system): Fog becomes `#0F1720`, Paper `#17212C`, Ink `#E6EBEF`, Haze `#26305A`; Cobalt is lifted to `#5A70FF` for contrast. Every text pair meets WCAG AA.',
      '## Type',
      '- Scale on a 4:3 ratio: 13 / 17 / 22 / 30. Message text 17, line height 1.4. Sentence case everywhere, no all-caps labels.',
      '## Motion',
      '- **The signature:** the discovery pulse. Three rings, 2.4 s, ease-out, opacity 0.25 → 0. It runs only while scanning. With reduced motion it becomes a static set of rings.',
      '## Words',
      '- "Blue needs Bluetooth to find people nearby." with a single "Allow" action',
      '## Quality floor',
      '48 dp touch targets; TalkBack labels on the icon-only controls ("Create room", "Send", "Leave room"); visible focus rings in Cobalt; text scales to 200% without clipping; reduced motion respected.',
      '|  K A F A     ●●●        |   <- wide room name, member dots, no app bar',
    ]) {
      expect(design, contains(line));
    }
  });

  test('Martian Grotesk variable font and OFL licence are bundled', () {
    final font = File('assets/fonts/MartianGrotesk-VF.ttf');
    expect(font.existsSync(), isTrue);
    final bytes = font.readAsBytesSync();
    final text = String.fromCharCodes(bytes.take(4096));
    expect(text, contains('fvar'), reason: 'must be a variable font');
    expect(_read('assets/fonts/OFL.txt'), contains('SIL OPEN FONT LICENSE'));
    final pubspec = _read('pubspec.yaml');
    expect(pubspec, contains('family: MartianGrotesk'));
    expect(pubspec, contains('asset: assets/fonts/MartianGrotesk-VF.ttf'));
    expect(pubspec, isNot(contains('google_fonts')));
  });

  test('no colour or font-size literals outside lib/ui/theme.dart', () {
    final banned = RegExp(r'Color\(|Colors\.|fontSize:|Color\.from');
    final offending = <String>[];
    for (final file in _dartFiles('lib')) {
      if (file.path.replaceAll('\\', '/').endsWith('lib/ui/theme.dart')) {
        continue;
      }
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (banned.hasMatch(lines[i])) {
          offending.add('${file.path}:${i + 1}: ${lines[i].trim()}');
        }
      }
    }
    expect(offending, isEmpty);
    expect(File('lib/ui/theme.dart').existsSync(), isTrue);
  });

  test('old demo screens are removed', () {
    expect(File('lib/search_screen.dart').existsSync(), isFalse);
    expect(File('lib/blues_screen.dart').existsSync(), isFalse);
    final main = _read('lib/main.dart');
    expect(main, isNot(contains('Flutter Demo Home Page')));
    expect(main, isNot(contains('MyApp')));
  });

  test('flutter_blue_plus is gone and permission_handler stays', () {
    final pubspec = _read('pubspec.yaml');
    expect(pubspec, isNot(contains('flutter_blue_plus')));
    expect(pubspec, contains('permission_handler'));
    for (final file in _dartFiles('lib')) {
      expect(file.readAsStringSync(), isNot(contains('flutter_blue_plus')),
          reason: file.path);
    }
  });

  test('screens and app services never import plugins directly', () {
    const plugins = [
      'package:nearby_connections',
      'package:permission_handler',
      'package:path_provider',
      'package:image_picker',
    ];
    final files = [
      ..._dartFiles('lib/ui'),
      File('lib/app/services.dart'),
      File('lib/app/name_store.dart'),
      File('lib/app/permission_gate.dart'),
    ];
    for (final file in files) {
      final src = file.readAsStringSync();
      for (final p in plugins) {
        expect(src, isNot(contains(p)), reason: file.path);
      }
    }
  });
}
