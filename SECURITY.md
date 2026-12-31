# Security policy

## Reporting a vulnerability

Please **do not** open a public GitHub issue for security problems.

Channel: **GitHub Private vulnerability reporting** — open the `Security` tab of
this repository and submit a report there. The advisory draft is visible only to
the maintainers and the reporter, and a fix can be coordinated from the same
place.

If GitHub PVR is unavailable to you, open a minimal public issue asking a
maintainer to reach out — **do not include vulnerability details in it.**

We aim to:

- Acknowledge receipt within **2 business days**.
- Provide a triage assessment within **5 business days**.
- Ship a fix or mitigation for confirmed High/Critical issues within **30 days**.

## Scope

In scope:

- The Flutter scanner app in this repository (`lib/`, `_native_overrides/`,
  `setup.sh`, the CI workflows).

Out of scope:

- The Kadenz backend that issues and signs tickets — it is a separate service.
  Report backend issues through the same private channel; they will be routed.
- Third-party services and packages we depend on (Apple, Google, pub.dev
  packages) — please report those to the respective vendor upstream.
- Local-development-only configuration that requires the attacker to already
  have the developer's machine.

## How the scanner protects tickets

- **No signing secret on the device.** Offline validation matches SHA-256
  digests of tokens the server has already signed.
- **Manifest signatures** are verified with Ed25519 public keys. The release
  workflow requires the key and builds an app that refuses an unsigned manifest.
- **Session tokens** are stored with `flutter_secure_storage`; on iOS they stay
  on the device and are readable only while it is unlocked. Signing in again
  ends the previous session where the server can be reached.
- **Local data.** Signing out deletes manifests, the event list and admission
  times. Queued admissions are sent only under the account that made them.
- **Transport.** The default endpoint is HTTPS, and a release build does not
  start with any other scheme. Debug builds may use plain HTTP for local
  development.
- **App switcher.** The app covers its content while it is not in front.
- **No device attestation yet.** The client code for it is not wired in (#77).
- Release builds use `--obfuscate` and `--split-debug-info`. This is hardening,
  not a security boundary.

## Supported versions

Security fixes target the latest released version. Given the app's small
surface, older builds are not separately backported — update to the latest
release.
