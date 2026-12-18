# blue_chat

Flutter prototype of a Bluetooth / Nearby Connections chat app, built for Android first
(iOS is out of scope for now).

## Screens

The look and words follow `docs/DESIGN.md` ("the signal field"); tokens live in
`lib/ui/theme.dart`, the only file allowed colour or font-size literals.

- `lib/main.dart`: runs `BlueApp` with the real services (`lib/app/real_services.dart`).
- `lib/ui/app.dart`: `BlueApp`, which shows `NameScreen` on first launch and `HomeScreen` after that.
- `lib/ui/home_screen.dart`: discovery (scans while visible, pulse), inline join with a
  password, inline create, and the permission prompt (`permission_view.dart`).
- `lib/ui/chat/`: `ChatScreen` and `RoomSession` (one adapter over `RoomHost`/`RoomClient`).
- `lib/core/`: rooms protocol (pure Dart, no plugins). `lib/transport/nearby_transport.dart`
  implements `ChatTransport` on `nearby_connections`.
- UI talks to plugins only through `AppServices` (`lib/app/services.dart`): transport
  factory, `NameStore`, `PermissionGate`.

## Gate commands

All of these must pass before work is done:

```sh
dart format --set-exit-if-changed .
flutter analyze
flutter test
```

CI also runs `flutter build apk --debug`.

## Testing rules

- Widget tests must not call platform-channel plugins (`nearby_connections`,
  `permission_handler`, `image_picker`, `path_provider`). Pass fakes through
  `AppServices` (see `test/fakes/fake_services.dart`: `TestWorld`, `pumpBlue`).
- The discovery pulse animates forever: use `settle(tester)` / `pump(duration)`, not
  `pumpAndSettle`.
- In `testWidgets`, never `await` a broadcast-subscription `cancel()` in lib code: it
  resumes in the root zone and stalls fake async.
- Real radio behaviour is tested manually on two devices.

## Android

- Gradle uses the declarative plugin DSL (`*.gradle.kts`), Java/Kotlin 17, `minSdk = 24`.
- Bluetooth/Nearby permissions are declared in `android/app/src/main/AndroidManifest.xml`.
