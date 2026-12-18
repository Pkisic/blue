# Factory notes

## 002 rooms core
- Password check: HMAC-SHA256 challenge-response, documented in
  `lib/core/password_proof.dart`. Verifier = SHA-256('blue-room-v1|room|password');
  only the verifier is stored by the host, nothing secret goes on the wire.
- `RoomClient` takes no `Random` (the plan listed one): the client needs no
  randomness, so the parameter would be dead code.
- Frames are sent through a `SendQueue` so they leave in call order even on a
  real async transport.
- `JoinResult` has `rejected` (e.g. blank name) and `connectionLost` besides
  `joined` / `wrongPassword`.
- Order is per sender (send order); the sender echoes its own messages locally.
