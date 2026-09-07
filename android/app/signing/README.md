# Android Release signing

Release signing is intentionally pinned to this project directory.

Required project files:

- `android/app/signing/release.keystore` — private, Git-ignored
- `android/app/signing/release.properties` — private, Git-ignored
- `android/app/signing/release.cer` — public X.509 certificate, tracked in Git

Keep a secure backup of the two private files and restore the exact same signing key when moving the project to another machine. Do not regenerate the key for routine builds or releases. The public `release.cer` is the continuity anchor: Gradle compares the certificate encoded in the active keystore directly against this file.

`buildTypes.release` uses only the dedicated Release signing configuration. If any required signing file is missing, credentials are unavailable, or the public certificate no longer matches the keystore, the Release build must fail instead of falling back to the Android debug key.

When a project changes from an older certificate to this Release certificate, existing installations signed by the old certificate need one uninstall/reinstall. After that migration, every later version must continue using this same Release key.
