/// Returns [value] trimmed, or throws [ArgumentError] when it is empty or
/// whitespace only.
String requireNonBlank(String value, String field) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) {
    throw ArgumentError.value(value, field, 'must not be empty');
  }
  return trimmed;
}

/// Whether [value] has any non-whitespace character.
bool isNonBlank(String value) => value.trim().isNotEmpty;
