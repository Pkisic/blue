# blue_chat

Flutter prototype of a Bluetooth / Nearby Connections chat app, built for Android first
(iOS is out of scope for now).

## Screens

- `lib/main.dart`: `MyApp` and the home page ("Flutter Demo Home Page"). It has a user-name
  field and a Bluetooth button that opens the BLE screen.
- `lib/blues_screen.dart`: BLE flow on `flutter_blue_plus`: adapter state → find devices
  (scan/connected list) → device screen (services, characteristics, descriptors, MTU).
- `lib/search_screen.dart`: Nearby Connections demo (permissions via `permission_handler`,
  advertise/discover, bytes and file payloads). It is standalone and nothing imports it yet.

## Gate commands

All of these must pass before work is done:

```sh
dart format --set-exit-if-changed .
flutter analyze
flutter test
```

CI also runs `flutter build apk --debug`.

## Testing rules

- Widget tests must not call platform-channel plugins (`flutter_blue_plus`,
  `nearby_connections`, `permission_handler`, `image_picker`, `path_provider`). Test
  screens that make no plugin calls on first build, or guard/inject the plugin calls.
- Real radio behaviour is tested manually on two devices.

## Android

- Gradle uses the declarative plugin DSL (`*.gradle.kts`), Java/Kotlin 17, `minSdk = 24`.
- Bluetooth/Nearby permissions are declared in `android/app/src/main/AndroidManifest.xml`.
