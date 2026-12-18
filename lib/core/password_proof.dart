import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Room password check by HMAC-SHA256 challenge-response.
///
/// * Both sides derive a verifier:
///   `SHA-256(utf8('blue-room-v1|' + roomName + '|' + password))`.
///   The host keeps only this verifier, never the plain password.
/// * For each join attempt the host sends a fresh random 16-byte nonce.
/// * The joiner answers with `HMAC-SHA256(key: verifier, nonce ‖ utf8(name))`.
/// * The host recomputes the HMAC and compares in constant time.
///
/// Neither the password nor the verifier is ever sent, and a captured proof
/// is useless for a later attempt because the nonce changes. A captured
/// nonce and proof still allow an offline dictionary attack on weak
/// passwords; message bodies are not encrypted (both are out of scope).
class PasswordVerifier {
  PasswordVerifier._(this.bytes);

  factory PasswordVerifier.derive(String roomName, String password) {
    final input = utf8.encode('blue-room-v1|$roomName|$password');
    return PasswordVerifier._(Uint8List.fromList(sha256.convert(input).bytes));
  }

  /// The 32-byte verifier. Keep it local; never send it.
  final Uint8List bytes;

  /// The proof a joiner called [name] sends for [nonce].
  Uint8List proof(List<int> nonce, String name) {
    final hmac = Hmac(sha256, bytes);
    final mac = hmac.convert([...nonce, ...utf8.encode(name)]);
    return Uint8List.fromList(mac.bytes);
  }

  /// Whether [mac] is the right proof for [nonce] and [name].
  bool verify(List<int> nonce, String name, List<int> mac) {
    final expected = proof(nonce, name);
    if (mac.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < expected.length; i++) {
      diff |= expected[i] ^ mac[i];
    }
    return diff == 0;
  }
}

/// A fresh 16-byte challenge nonce from [random] (default: secure).
Uint8List newNonce([Random? random]) {
  final rng = random ?? Random.secure();
  return Uint8List.fromList(List.generate(16, (_) => rng.nextInt(256)));
}
