# Publishing Checklist

Use this checklist when creating the public GitHub repository.

## Before First Push

- [ ] Choose the final GitHub owner and repository name.
- [ ] Replace the clone URL in `README.md` if needed.
- [ ] Confirm the maintainer contact path in `SECURITY.md`.
- [ ] Run `./Scripts/check-oss-ready.sh`.
- [ ] Confirm `Command Center` covers the intended Apple `container` CLI release.
- [ ] Confirm `git add --dry-run .` does not include `.pkg`, `expanded/`, `.build`, or `Build`.

## GitHub Repository Settings

- [ ] Enable Issues.
- [ ] Enable Discussions if desired.
- [ ] Enable private vulnerability reporting.
- [ ] Add repository topics:
  - `macos`
  - `swiftui`
  - `containers`
  - `apple-container`
  - `docker-desktop-alternative`
- [ ] Set repository description:

```text
Native macOS SwiftUI desktop app for Apple's container runtime.
```

## First Release

- [ ] Run `./Scripts/release-zip.sh`.
- [ ] Create a GitHub release from `CHANGELOG.md`.
- [ ] Attach `Build/AppleContainerDesktop-0.1.0.zip`.
- [ ] Note that the app embeds Apple's official signed `container` 0.12.1 payload.
- [ ] Add signing/notarization notes if the artifact is not yet Developer ID signed.
