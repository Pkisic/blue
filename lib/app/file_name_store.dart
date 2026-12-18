import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'name_store.dart';

/// [NameStore] backed by `name.txt` in the app-support directory.
class FileNameStore implements NameStore {
  Future<File> _file() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/name.txt');
  }

  @override
  Future<String?> load() async {
    final file = await _file();
    if (!file.existsSync()) return null;
    final name = (await file.readAsString()).trim();
    return name.isEmpty ? null : name;
  }

  @override
  Future<void> save(String name) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    await file.writeAsString(name.trim());
  }
}
