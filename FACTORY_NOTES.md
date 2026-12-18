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

## 003 rooms UI
- Font: Martian Grotesk variable TTF from github.com/evilmartians/grotesk
  (`fonts/variable/MartianGrotesk[wdth,wght].ttf`, saved as
  `assets/fonts/MartianGrotesk-VF.ttf`) with its OFL.txt. Axes: wght 100–1000,
  wdth 75–200, so names use wdth 125 unclamped.
- Member count on Home: the host encodes it in the Nearby endpoint name as
  `room\u001Fcount` (`lib/transport/endpoint_name.dart`) and re-advertises on
  every join/leave. `DiscoveredRoom.memberCount` defaults to 1.
- Member list in a room: `AcceptedFrame.members` lists who was already there
  (host first); the joiner then tracks the host's "X joined"/"X left" lines.
- No auto-reconnect: when the host drops, the chat shows the dashed Fault line
  and "Reconnecting" and disables send. Rejoining needs the password again, so
  the user leaves and joins from Home.
- Renaming (long-press your own dot) saves the name for the next room; the
  current room keeps the old name (core names are fixed per session).
- Join failures other than a wrong password (rejected / connection lost) reuse
  the same inline Fault treatment with the "Wrong password" copy, because the
  design has no other copy for them.
- Home keeps rooms it has seen until it rescans (after leaving a room or on
  resume); `ChatTransport` has no "room lost" event yet. NearbyTransport ignores
  `onEndpointLost` during discovery (it is not a connection drop).
- Permissions: HandlerPermissionGate requires bluetoothScan/Advertise/Connect,
  nearbyWifiDevices and location. permission_handler reports permissions that
  don't exist on the running Android version as granted.
- Icons are drawn as 1.5 dp line glyphs (`lib/ui/widgets/line_glyph.dart`)
  instead of Material icons, to match the design's stroke.
- `RoomClient.discoverRooms` wraps the transport stream and `RoomHost.close`
  no longer awaits subscription cancels. Awaiting a broadcast cancel resumes in
  the root zone, which stalls widget tests under fake async.
- test/ui/permission_test.dart: `find.byType(ButtonStyleButton)` could never
  match (the class is abstract). It was changed to a subtype predicate with the
  same intent (exactly one button on screen).
- Widget tests tap right after `enterText` without a frame, so the Join control
  stays enabled and an empty password is ignored in the handler.
- `flutter build apk --debug` could not run in the factory sandbox (~/.gradle is read-only and a fresh GRADLE_USER_HOME cannot resolve the Gradle settings plugins offline). Left to CI.
