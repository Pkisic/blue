# Factory notes: 001-revive

- `flutter build apk --debug` could not be checked locally. The sandbox mounts `~/.gradle`
  read-only, and with a writable `GRADLE_USER_HOME` Gradle fails right away with
  "The settings are not yet available for build". A pristine `flutter create` project fails
  the same way, so this comes from the environment, not from this repo. CI runs the APK build.
- nearby_connections 4.x removed its permission/location helpers. `lib/search_screen.dart` now
  uses `permission_handler`. `enableLocationServices` has no direct equivalent, so that button
  requests the location permission and reports whether the location service is on.
- flutter_blue_plus 2.x: `connect()` uses `License.nonprofit` (`License.free` is deprecated;
  this is a personal prototype). `isDiscoveringServices` and the `services` stream were removed
  with no replacement. The device screen now shows a refresh button without a spinner and polls
  `servicesList`. `BluetoothConnectionState` has no `connecting` state, so the initial state
  shown is `disconnected`.
- `lib/search_screen.dart` is still not imported anywhere. It compiles and passes lint but is
  not wired into the app.
- `pubspec.lock` was gitignored. It is now committed (recommended for apps; the approved plan lists it).
