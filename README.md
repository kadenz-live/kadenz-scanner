# Kadenz Scanner

[![CI](https://github.com/kadenz-live/kadenz-scanner/actions/workflows/ci.yml/badge.svg)](https://github.com/kadenz-live/kadenz-scanner/actions/workflows/ci.yml)
[![OpenSSF Scorecard](https://api.securityscorecards.dev/projects/github.com/kadenz-live/kadenz-scanner/badge)](https://securityscorecards.dev/viewer/?uri=github.com/kadenz-live/kadenz-scanner)
[![License: MIT](https://img.shields.io/badge/License-MIT-informational.svg)](LICENSE)

iOS and Android app for door staff to validate event tickets by scanning their
QR code, online against the [Kadenz](https://kadenz.live) API or offline from a
pre-downloaded manifest. The backend that issues and signs tickets is a separate,
proprietary service.

**Status:** under development.

## Screenshots

Rendered by the golden tests with invented data. The camera picture is blank
because a test has no camera.

| Scanning | Yes | Already in | Not checked |
|---|---|---|---|
| <img src="test/goldens/scanning.png" width="180" alt="Camera screen with the number of people inside and the buttons for light, name or code, and more"> | <img src="test/goldens/scan_yes.png" width="180" alt="Green answer JA with name and ticket number above the camera strip"> | <img src="test/goldens/answer_already_in.png" width="180" alt="Amber answer SCHON DRIN with the time and a sentence to say"> | <img src="test/goldens/answer_retrying.png" width="180" alt="Light answer NICHT GEPRÜFT while the server does not reply"> |

| Sign-in | Choose the event | Without a network | Name or code |
|---|---|---|---|
| <img src="test/goldens/login.png" width="180" alt="Sign-in screen"> | <img src="test/goldens/events.png" width="180" alt="List of today's and later events"> | <img src="test/goldens/scanning_offline.png" width="180" alt="Camera screen with a banner saying there is no network and one admission is waiting"> | <img src="test/goldens/search.png" width="180" alt="Search by name with a button to let each ticket in"> |

## Features

- **Sign-in** with a Kadenz account, including the second factor: a code from an
  authenticator app or a recovery code. A passkey cannot be used here; the app
  says so.
- **Event picker** for today's and later events. A single event today opens on
  its own.
- **One answer per scan**, readable from a step away, each with its own colour,
  symbol, words, sound and vibration: yes, already in, another event, another
  day, not valid, no ticket, not checked, not in the list. A code that stays in
  view counts once. An answer the app does not know is never a yes.
- **Name or code search** to let somebody in without a readable ticket.
- **Without a network** the app keeps scanning from the list it loaded for the
  chosen event and sends the admissions later (see below).
- **German and English**, screen reader announcements, text size up to 200 %.
- Always dark.

## Offline validation

- The server signs each QR token (HMAC). The signing secret never reaches the
  device, and the app never parses the token.
- The list for no network (the offline manifest) is loaded when an event is
  chosen, renewed while there is a network, and used on its own when the server
  cannot be reached. It holds no names.
- The manifest lists a SHA-256 digest and a status per ticket. The app
  hashes the scanned token and admits it only if the digest is listed as
  `active`, the manifest has not expired and this device has not admitted it
  before. A code that is missing is answered with "not in the list", never with
  "no ticket": it may have been booked after the list was loaded.
- The manifest carries an Ed25519 signature. The app verifies it against the
  public keys compiled into the build, and accepts a manifest only for the event
  it names. The release workflow stops without a public key and builds an app
  that refuses an unsigned manifest.
- Offline scans are queued, each with an id of its own, and sent when the
  network is back, before anything new is checked. Two devices that are both
  offline can each admit the same ticket; the app lists those afterwards.
  A queued scan is only sent under the account that made it.
- A ticket this device has let in is answered with "already in" from then on.
- Expiry and scan times follow the server's clock. Setting the phone's clock
  back does not bring a manifest back that has run out.
- Signing out deletes the manifests, the event list and the admission times.
  Ids of admitted tickets stay until the event is over, and queued scans until
  they are sent. If the server says the account may no longer work a door, its
  manifest is deleted.

Code: [`door_machine.dart`](lib/scanning/door_machine.dart),
[`manifest_verifier.dart`](lib/services/manifest_verifier.dart),
[`offline_validator.dart`](lib/services/offline_validator.dart),
[`manifest_signing_keys.dart`](lib/security/manifest_signing_keys.dart).

## Why are `ios/` and `android/` not in the repo?

The Flutter SDK generates them, so they match the installed version. `setup.sh`
creates them and applies the overrides from `_native_overrides/`.

## First-time setup

```bash
./setup.sh
```

Requires Flutter 3.50.3, the version CI uses. The script runs `flutter create`,
sets Android `compileSdk` to 37, runs `flutter pub get`, applies the overrides
(camera permission, local-network access for development) and regenerates icons
and splash screen.

The bundle org id defaults to `com.example`; override it with
`ORG_ID=com.yourco.kadenz ./setup.sh`.

## Run

```bash
flutter run                       # production API (https://kadenz.live)
flutter run -d "iPhone 15 Pro"
flutter run -d emulator-5554
```

### Without a server

```bash
flutter run --dart-define=KADENZ_FAKE_SERVER=true
```

starts the app against a fake server inside the app, with one button per possible
answer where the camera would be. Sign in with any e-mail address and password;
an address containing `code`, `passkey` or `none` shows those sign-in paths. The
flag works in debug builds only, and nothing it does is stored.

### API base URL

The address is fixed when the app is built: `--dart-define=KADENZ_API=<url>`,
otherwise `https://kadenz.live`. It cannot be changed on the device.

```bash
# iOS simulator
flutter run --dart-define=KADENZ_API=http://localhost:3000

# Android emulator (uses host loopback alias 10.0.2.2)
flutter run --dart-define=KADENZ_API=http://10.0.2.2:3000

# Physical device on the same Wi-Fi
flutter run --dart-define=KADENZ_API=http://<MAC-IP>:3000
```

iOS allows `http://` to localhost / `*.local` / RFC1918 via the
`NSAllowsLocalNetworking` ATS exception in
`_native_overrides/ios/Info.plist.patch.plist`; that key does not widen to
public hosts. On Android, only debug builds permit plain HTTP. A release build
does not start with an address that is not `https`.

To sign in you need an account that may scan on the Kadenz backend you point the
app at. A local development backend seeds its own demo accounts.

## Build for release

```bash
flutter build apk --release   --dart-define=KADENZ_API=https://kadenz.live
flutter build ios --release   --dart-define=KADENZ_API=https://kadenz.live
```

CI (`.github/workflows/release.yml`) pins `--dart-define=KADENZ_API=https://kadenz.live`
explicitly so the production endpoint is part of the release record. It also
passes the manifest public key from the repository variable
`KADENZ_MANIFEST_SIGNING_KEYS` and
`--dart-define=KADENZ_REQUIRE_MANIFEST_SIGNATURE=true`, and fails if the
variable is not set.

## Fonts and sounds

Antonio and Inter are bundled under the SIL Open Font License 1.1; the licence
texts lie beside the files in [`assets/fonts`](assets/fonts) and are shown in the
app under the open-source licences.

The sounds `success.wav`, `fail.wav`, `already.wav` and `open.wav` are made by
[`tool/make_sounds.py`](tool/make_sounds.py) (Python standard library only).

## Golden tests

`test/golden_test.dart` draws the screens at 390 x 844, most of them again with
text at 200 %. They run on macOS only, since other platforms draw text
differently. After a deliberate change:

```bash
flutter test --update-goldens test/golden_test.dart
```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). In short: open an issue first, keep PRs
focused, and make sure `flutter analyze && flutter test` is green.

## Security

Please report vulnerabilities privately — see [SECURITY.md](SECURITY.md). Do not
open a public issue for security problems.

## License

[MIT](LICENSE) © 2026 Yves Vogl. The Kadenz backend and brand are not covered by
this license.
