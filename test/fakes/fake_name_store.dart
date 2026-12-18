import 'package:blue_chat/platform/name_store.dart';

/// In-memory [NameStore].
class FakeNameStore implements NameStore {
  FakeNameStore([this.name]);

  String? name;
  final List<String> saved = [];

  @override
  Future<String?> load() async => name;

  @override
  Future<void> save(String value) async {
    name = value;
    saved.add(value);
  }
}
