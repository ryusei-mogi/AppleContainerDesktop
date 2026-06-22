# Signing and Notarization

Current public release artifacts are not Developer ID signed or notarized.

This document records the intended path for maintainers.

## Goals

- Sign the `.app` bundle with a Developer ID Application certificate.
- Preserve the bundled Apple `container` payload.
- Notarize the app bundle or final zip.
- Staple notarization tickets where appropriate.
- Document verification commands in release notes.

## Current Build

`Scripts/build-app.sh` currently performs ad-hoc signing:

```sh
codesign --force --deep --sign - Build/AppleContainerDesktop.app
```

This is enough for local development but not for smooth public distribution.

## Future Release Flow

Expected maintainer flow:

```sh
./Scripts/release-zip.sh
codesign --force --deep --options runtime --sign "Developer ID Application: <TEAM>" Build/AppleContainerDesktop.app
ditto -c -k --keepParent Build/AppleContainerDesktop.app Build/AppleContainerDesktop-<version>.zip
xcrun notarytool submit Build/AppleContainerDesktop-<version>.zip --keychain-profile <profile> --wait
```

Exact commands may change after entitlements and hardened runtime requirements are finalized.

## Verification Ideas

```sh
codesign --verify --deep --strict --verbose=2 Build/AppleContainerDesktop.app
spctl --assess --type execute --verbose Build/AppleContainerDesktop.app
```

Do not claim a release is signed or notarized unless these checks have been performed on the final artifact.
