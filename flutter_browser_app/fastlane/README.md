fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

## Android

### android check_auth

```sh
[bundle exec] fastlane android check_auth
```

Verify Play Console service account credentials

### android build_aab

```sh
[bundle exec] fastlane android build_aab
```

Build release AAB (requires android/key.properties or AARTIQ_KEYSTORE_* env vars)

### android metadata

```sh
[bundle exec] fastlane android metadata
```

Upload localized store metadata, graphics, and screenshots (no binary)

### android internal

```sh
[bundle exec] fastlane android internal
```

Build signed AAB and upload to Google Play Internal Testing track

### android beta

```sh
[bundle exec] fastlane android beta
```

Build signed AAB and upload to Google Play Open/Closed Beta track

### android production

```sh
[bundle exec] fastlane android production
```

Build signed AAB and upload to Google Play Production track

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
