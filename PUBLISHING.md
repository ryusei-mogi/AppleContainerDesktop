# Release and Publishing Checklist

Use this checklist when publishing a new release.

## Repository Setup

- [ ] Issues are enabled.
- [ ] Private vulnerability reporting is enabled.
- [ ] Repository topics are set:
  - `macos`
  - `swiftui`
  - `containers`
  - `apple-container`
  - `container-desktop`
- [ ] Repository description is set:

```text
Native macOS SwiftUI desktop app for Apple's container runtime.
```

## Before Tagging

- [ ] Confirm the target Apple `container` version in `README.md`, `NOTICE`, and `Vendor/apple-container/<version>/README.md`.
- [ ] Confirm Command Center coverage for the target CLI release.
- [ ] Confirm installation, troubleshooting, privacy, and known-limitations docs are current.
- [ ] Run `./Scripts/check-oss-ready.sh`.
- [ ] Run `./Scripts/smoke-gui-refresh.sh`.
- [ ] Run `./Scripts/release-zip.sh`.
- [ ] Confirm `git status --short` is clean.
- [ ] Confirm `git add --dry-run .` does not include:
  - `.pkg`
  - `expanded/`
  - `.build`
  - `Build`

## Release Artifact

The release zip is created by:

```sh
./Scripts/release-zip.sh
```

Expected output:

```text
Build/AppleContainerDesktop-<version>.zip
```

## GitHub Release

- [ ] Create a tag such as `v0.1.2` or the next semantic version.
- [ ] Create release notes from `CHANGELOG.md`.
- [ ] Attach the zip artifact from `Build/`.
- [ ] State whether the artifact is signed and notarized.
- [ ] State which Apple `container` payload is embedded.

## Current Distribution Note

Current public release artifacts are not Developer ID signed or notarized. Keep that clear in release notes until signing is added.

See [docs/SIGNING_AND_NOTARIZATION.md](docs/SIGNING_AND_NOTARIZATION.md).
