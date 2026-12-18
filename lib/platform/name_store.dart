import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Where the user's chosen name is kept between launches.
abstract class NameStore {
  /// The saved name, or null on first launch.
  Future<String?> load();

  Future<void> save(String name);
}

/// [NameStore] backed by a small file in the app support directory.
class FileNameStore implements NameStore {
  Future<File> _file() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/name.txt');
  }

  @override
  Future<String?> load() async {
    final file = await _file();
    if (!await file.exists()) return null;
    final name = (await file.readAsString()).trim();
    return name.isEmpty ? null : name;
  }

  @override
  Future<void> save(String name) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    await file.writeAsString(name.trim(), flush: true);
  }
}

/// Remembers the last loaded or saved name so it can be read synchronously
/// (the radio layer needs it as the endpoint nickname).
class CachedNameStore implements NameStore {
  CachedNameStore(this._inner);

  final NameStore _inner;
  String? current;

  @override
  Future<String?> load() async => current = await _inner.load();

  @override
  Future<void> save(String name) async {
    await _inner.save(name);
    current = name.trim();
  }
}
