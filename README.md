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
- **One answer per scan**, readable from a step away, in words, with a symbol, a
  colour, a sound and a vibration: among others yes, already in, out, another
  event, another day, not valid, no ticket, not checked, not in the list. A code
  that stays in view counts once. An answer the app does not know is never a
  yes, and neither is one that does not say back which way was scanned.
- **Out and in again**, for events with a way out: two ways, "Rein" and "Raus".
  The way that is on stands large in the camera picture, in words, with an arrow
  and a fill of its own. It is kept per event and starts on "Rein". "Already in"
  offers to let somebody coming from inside go out; somebody who went out less
  than two minutes ago is asked about before coming back. The counter counts
  first entries, and who is inside right now once somebody was scanned out. That
  number is no count for fire safety.
- **Passes** for crew, acts and press: the phone asks once where it stands
  (door, backstage or photo pit), shows it in the header and lets you change it.
  A yes to a pass shows its kind, the name where the account may read names, and
  all three places, good or not.
- **Name or code search** to let somebody in without a readable ticket: tickets,
  invited guests with the name of who invited them, and names with a pass.
  Guests and passes are let in after one look at the name. Each ticket says
  whether its holder is not in yet, inside or outside, and has the button that
  fits: let in, or let out. Going out and coming back by name are answered
  large, like a scan, and need a network.
- **Chips** that stand for a ticket once somebody was let in (see below).
- **Without a network** the app keeps scanning from the list it loaded for the
  chosen event and sends the admissions later (see below).
- **German and English**, screen reader announcements, text size up to 200 %.
- Always dark.

## Offline validation

- The server signs each QR token (HMAC). The signing secret never reaches the
  device. The app reads one thing from a token, whether it is a pass, so that a
  pass is looked up only among passes and a ticket only among tickets.
- The list for no network (the offline manifest) is loaded when an event is
  chosen, renewed while there is a network, and used on its own when the server
  cannot be reached. It holds no names.
- The manifest lists a SHA-256 digest and a status per ticket. The app
  hashes the scanned token and admits it only if the digest is listed as
  `active`, the manifest has not expired and this device has not admitted it
  before. A code that is missing is answered with "not in the list", never with
  "no ticket": it may have been booked after the list was loaded.
- Out and in again works without a network for whom this device scanned out or
  the list shows as out. A new day at the door starts with everybody outside.
- Passes are in the list with their digests, the digest of their typed code, the
  places and the times, without names. The only thing kept and sent about a
  pass is the first arrival of each name per day.
- Typed codes work without a network too, `TIX-` or `PASS-` and twelve
  characters, or the twelve alone: the list holds a digest of each code, and a
  typed ticket is judged like a scanned one, in and out, and sent later with its
  code. A list without ticket codes leaves typed ticket codes to the server.
  Without a list nothing about a typed code is kept, and the screen says so.
- The manifest carries an Ed25519 signature. The app verifies it against the
  public keys compiled into the build, and accepts a manifest only for the event
  it names. The release workflow stops without a public key and builds an app
  that refuses an unsigned manifest.
- Offline scans are queued with their way and an id of their own, and sent in
  order when the network is back, before anything new is checked. Two devices
  that are both offline can each admit the same ticket; the app lists those
  afterwards, as it does anything else the server does not take; what was sent
  is not sent again. A queued scan is only sent under the account that made it.
  The scanned or typed code it needs for that is kept in the secure storage of
  the device until then.
- A ticket this device has let in is not let in a second time: it is answered
  with "already in" until it is scanned out.
- Expiry and scan times follow the server's clock. A queued scan carries the
  phone's time and the last known difference to the server's. Setting the
  phone's clock back does not bring a manifest back that has run out.
- Signing out deletes the manifests, the event list, the admission times and
  who was scanned in or out.
  Ids of admitted tickets stay until the event is over, and queued scans until
  they are sent, also when the manifest goes.
- A manifest is also deleted
  - when the app starts or shows the events, with or without a network, once it
    has run out and the day of its event is over. A night counts to the evening
    before until six. Where the phone's clock and the last known time of the
    server differ, the earlier one counts.
  - when the server no longer names an event whose day is over.
  - when the server says the account may no longer work this door, and all of
    them when it may work no door.

  Until one of these happens it stays on the phone.

Code: [`door_machine.dart`](lib/scanning/door_machine.dart),
[`manifest_verifier.dart`](lib/services/manifest_verifier.dart),
[`offline_validator.dart`](lib/services/offline_validator.dart),
[`presence.dart`](lib/scanning/presence.dart),
[`manifest_signing_keys.dart`](lib/security/manifest_signing_keys.dart).

## Chips

An NFC chip can stand for a free or guest ticket for one evening, for example on
a wristband. Held to the phone it gets the same answer as the code of the
ticket, in and out, with and without a network. Camera and chip work side by
side; the code and the chip of one ticket, read one after the other, count once,
and the answer says "Same ticket as before".

- **Link**: after a yes, and when the ticket is in already, "Link chip" asks to hold the chip to the phone. This
  needs a network, and it can be undone. The ticket has to be there: its code
  goes along, so after a yes to a chip only an account that may search by name
  is offered it, and so it is for a ticket that is in already and has a chip. A
  chip that stands for another ticket is moved only after a question.
- **Remove**: "Remove chip" is on every answer for a ticket with a chip and
  beside the ticket in the search. Phones without a network accept the chip
  until they are back online.
- **Which chips**: NTAG21x and MIFARE Ultralight with a number of 7 bytes. The
  phone asks for the kind of chip first. The number of anything else, such as a
  bank or an identity card, is not passed on, kept or sent. The app never reads
  or writes the content of a chip.
- **Without a network**: the list carries a key for the event and, beside a
  ticket, the SHA-256 digest of a chip's digest. The digest itself is an
  HMAC-SHA256 of the number with that key. Only the digest, never the number, is
  kept with a waiting scan, in the secure storage. Key and digests are part of
  the list and go when it goes (see above). A chip the list does not have is
  "not in the list"; the code on the ticket still works.

What the phone needs:

- **Android**: NFC, switched on. Reading is on as long as the scanner is open.
- **iPhone**: every reading starts with a button, because iOS shows a sheet of
  its own. Without the entitlement below the app reads no chips.
- Without NFC, or with NFC off, the app scans codes as ever. "More" says in one
  line whether the phone reads chips.

What the iPhone build needs: the capability "NFC Tag Reading" on the app id and a
provisioning profile made with it. Then

```bash
IOS_NFC=true ./setup.sh
```

adds the entitlement `com.apple.developer.nfc.readersession.formats` with `TAG`
and marks the build as one that reads chips. It is off by default, since a build
signed with a profile that lacks the capability fails. The usage text
`NFCReaderUsageDescription` is in every build.

The reading is a small plugin in
[`packages/kadenz_chip_reader`](packages/kadenz_chip_reader), without third-party
code. With the fake server, buttons where the camera would be hold made-up chips
to the phone.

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
event has a way out and passes: the `ok` ticket can go out and come back, and in
the search `bran` finds bookings, `mara` guests and `kim` passes. Codes to type
are `TIX-FAKE-TICK-0001` and `PASS-FAKE-PASS-0001`. The flag works in debug builds only, and nothing
it does is stored.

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
