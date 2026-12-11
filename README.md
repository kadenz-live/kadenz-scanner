# Kadenz Scanner

[![CI](https://github.com/kadenz-live/kadenz-scanner/actions/workflows/ci.yml/badge.svg)](https://github.com/kadenz-live/kadenz-scanner/actions/workflows/ci.yml)
[![OpenSSF Scorecard](https://api.securityscorecards.dev/projects/github.com/kadenz-live/kadenz-scanner/badge)](https://securityscorecards.dev/viewer/?uri=github.com/kadenz-live/kadenz-scanner)
[![License: MIT](https://img.shields.io/badge/License-MIT-informational.svg)](LICENSE)

iOS and Android app for door staff to validate event tickets by scanning their
QR code, online against the [Kadenz](https://kadenz.live) API or offline from a
pre-downloaded manifest. The backend that issues and signs tickets is a separate,
proprietary service.

## Offline validation

- The server signs each QR token (HMAC). The signing secret never reaches the
  device, and the app never parses the token.
- The offline manifest lists a SHA-256 digest and a status per ticket. The app
  hashes the scanned token and admits it only if the digest is listed as
  `active`, the manifest has not expired and this device has not admitted it
  before.
- The manifest carries an Ed25519 signature. The app verifies it against the
  public keys compiled into the build, and accepts a manifest only for the event
  it names. No production key is pinned yet, so release builds currently treat
  the manifest as unsigned
  ([#76](https://github.com/kadenz-live/kadenz-scanner/issues/76)).
- Offline scans are queued and reconciled with the server later. Two devices
  that are both offline can each admit the same ticket; reconcile reports it as
  a conflict.

Code: [`manifest_verifier.dart`](lib/services/manifest_verifier.dart),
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

### API base URL

The scanner resolves its API base URL in this order:

1. **Compile-time** — `--dart-define=KADENZ_API=<url>`. Wins over everything.
2. **Stored override** — set via the in-app settings screen (gear icon),
   persisted to `flutter_secure_storage`.
3. **Default** — `https://kadenz.live` (compiled in).

The settings screen surfaces the active URL and its source. The login screen
shows a loud amber banner if the resolved URL is not HTTPS or if `GET /healthz`
does not return 2xx.

#### Local development overrides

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
`_native_overrides/ios/Info.plist.patch.plist`. Production traffic still must be
HTTPS; that ATS key does not widen to public hosts. On Android, only debug
builds permit plain HTTP.

To sign in you need a `scanner`- or `admin`-role account on the Kadenz backend
you point the app at. A local development backend seeds its own demo accounts.

## Build for release

```bash
flutter build apk --release   --dart-define=KADENZ_API=https://kadenz.live
flutter build ios --release   --dart-define=KADENZ_API=https://kadenz.live
```

CI (`.github/workflows/release.yml`) pins `--dart-define=KADENZ_API=https://kadenz.live`
explicitly so the production endpoint is part of the release record.

## Features

- **Login** as a `scanner` or `admin` user against the Kadenz API.
- **Event picker** lists today's and upcoming events.
- **Camera scanner** (`mobile_scanner`) reads ticket QR payloads.
- **Live validation** against `POST /api/v1/scanner/tickets/validate`.
- **Offline validation** and later reconcile (see above).
- **Visual + audio feedback** with green / amber / red result panels.
- **Configurable API endpoint** persisted via `flutter_secure_storage`.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). In short: open an issue first, keep PRs
focused, and make sure `flutter analyze && flutter test` is green.

## Security

Please report vulnerabilities privately — see [SECURITY.md](SECURITY.md). Do not
open a public issue for security problems.

## License

[MIT](LICENSE) © 2026 Yves Vogl. The Kadenz backend and brand are not covered by
this license.
