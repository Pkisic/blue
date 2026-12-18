import 'package:blue_chat/transport/endpoint_name.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('endpoint name encodes and decodes room name and member count', () {
    final encoded = encodeEndpointName('Kafa', 3);
    expect(encoded, 'Kafa\u001F3');
    final decoded = decodeEndpointName(encoded);
    expect(decoded.roomName, 'Kafa');
    expect(decoded.memberCount, 3);
  });

  test('a name without a count decodes as one member', () {
    final decoded = decodeEndpointName('Studio');
    expect(decoded.roomName, 'Studio');
    expect(decoded.memberCount, 1);
  });

  test('a broken count decodes as one member', () {
    expect(decodeEndpointName('Studio\u001Fx').memberCount, 1);
    expect(decodeEndpointName('Studio\u001F0').memberCount, 1);
  });
}
