import 'dart:convert';
import 'dart:typed_data';

import 'package:blue_chat/core/password_proof.dart';
import 'package:blue_chat/core/protocol.dart';
import 'package:blue_chat/core/room_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

bool containsSubsequence(List<int> haystack, List<int> needle) {
  outer:
  for (var i = 0; i + needle.length <= haystack.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) continue outer;
    }
    return true;
  }
  return false;
}

void main() {
  test(
      'the password never appears on the wire; the join uses an HMAC-SHA256 challenge proof',
      () async {
    const password = 'correct horse battery';
    final h = Harness(roomName: 'Attic', password: password);
    await h.startHost();
    final ana = await h.join('j1', 'Ana');
    final eve = await h.join('j2', 'Eve', password: 'guess');
    expect(ana.result, JoinResult.joined);
    expect(eve.result, JoinResult.wrongPassword);

    final verifier = PasswordVerifier.derive('Attic', password);
    final forbidden = <List<int>>[
      utf8.encode(password),
      utf8.encode(base64.encode(utf8.encode(password))),
      utf8.encode('guess'),
      verifier.bytes,
      utf8.encode(base64.encode(verifier.bytes)),
    ];
    expect(h.network.frames, isNotEmpty);
    for (final frame in h.network.frames) {
      for (final needle in forbidden) {
        expect(containsSubsequence(frame.bytes, needle), isFalse,
            reason: 'secret leaked in ${utf8.decode(frame.bytes)}');
      }
    }

    // The join carried a challenge and an HMAC-SHA256 proof of it.
    final decoded = h.network.frames.map((f) => Frame.decode(f.bytes)).toList();
    final challenge = decoded.whereType<ChallengeFrame>().first;
    final proof = decoded.whereType<ProofFrame>().first;
    expect(challenge.nonce, hasLength(16));
    expect(proof.mac, hasLength(32));
    expect(verifier.verify(challenge.nonce, 'Ana', proof.mac), isTrue);
    expect(verifier.verify(challenge.nonce, 'Eve', proof.mac), isFalse);

    // Replaying a captured proof against a fresh challenge fails.
    final raw = h.network.peer('raw');
    final replies = <Frame?>[];
    raw.incoming.listen((m) => replies.add(Frame.decode(m.bytes)));
    await raw.connect('host');
    await raw.send('host', const JoinRequestFrame('Ana').encode());
    await pumpEventQueue();
    final fresh = replies.whereType<ChallengeFrame>().single;
    expect(fresh.nonce, isNot(equals(challenge.nonce)));
    await raw.send('host', ProofFrame(proof.mac).encode());
    await pumpEventQueue();
    expect(replies.last, isA<RejectedFrame>());
    expect((replies.last as RejectedFrame).reason, 'wrong_password');
    expect(h.host.memberNames, ['Ana']);
  });

  test('verifier and proof are deterministic and bound to room and password',
      () {
    final v = PasswordVerifier.derive('Room', 'pw');
    final nonce = Uint8List.fromList(List.generate(16, (i) => i));
    expect(v.bytes, hasLength(32));
    expect(v.bytes, PasswordVerifier.derive('Room', 'pw').bytes);
    expect(v.bytes, isNot(PasswordVerifier.derive('Room2', 'pw').bytes));
    expect(v.bytes, isNot(PasswordVerifier.derive('Room', 'pw ').bytes));
    final mac = v.proof(nonce, 'Ana');
    expect(v.verify(nonce, 'Ana', mac), isTrue);
    expect(PasswordVerifier.derive('Room', 'other').verify(nonce, 'Ana', mac),
        isFalse);
    expect(v.verify(nonce, 'Ana', mac.sublist(1)), isFalse);
    expect(newNonce(), hasLength(16));
  });
}
