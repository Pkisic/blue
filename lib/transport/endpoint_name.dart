/// A room as announced in a Nearby endpoint name.
class EndpointName {
  const EndpointName(this.roomName, this.memberCount);

  final String roomName;
  final int memberCount;
}

/// Separates the room name from the member count (ASCII unit separator,
/// which a typed room name never contains).
const endpointNameSeparator = '\u001F';

/// Encodes [roomName] and [memberCount] as one endpoint name.
String encodeEndpointName(String roomName, int memberCount) =>
    '$roomName$endpointNameSeparator$memberCount';

/// Decodes an endpoint name; a missing or broken count reads as 1.
EndpointName decodeEndpointName(String endpointName) {
  final at = endpointName.lastIndexOf(endpointNameSeparator);
  if (at < 0) return EndpointName(endpointName, 1);
  final count = int.tryParse(endpointName.substring(at + 1));
  return EndpointName(
    endpointName.substring(0, at),
    count == null || count < 1 ? 1 : count,
  );
}
