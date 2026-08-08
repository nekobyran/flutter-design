# Android Release signing

Release signing is intentionally pinned to this project directory.

Required local files:

- `android/app/signing/release.keystore`
- `android/app/signing/release.properties`

Both files are ignored by Git because they contain private signing material. Keep a secure backup and restore the exact same files when moving the project to another machine. Do not regenerate the key for routine builds or releases.

`buildTypes.release` uses only the dedicated Release signing configuration. If either file is missing or its required values are unavailable, the Release build must fail instead of falling back to the Android debug key.

When a project changes from an older certificate to this Release certificate, existing installations signed by the old certificate need one uninstall/reinstall. After that migration, every later version must continue using this same Release key.
