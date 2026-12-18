/// Remembers the user's name between launches.
abstract class NameStore {
  /// The saved name, or null on first launch.
  Future<String?> load();

  /// Saves [name] for later launches.
  Future<void> save(String name);
}
