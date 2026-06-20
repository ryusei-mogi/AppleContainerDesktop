# Apple container 0.12.1 vendor payload

This directory stores Apple's official signed installer package for `container` 0.12.1.

- Source: https://github.com/apple/container/releases/tag/0.12.1
- Asset: `container-0.12.1-installer-signed.pkg`
- Published: 2026-04-29
- Signature check on this machine: signed by `Developer ID Installer: Apple Inc. - Containerization (UPBK2H6LZM)` and trusted by Apple notarization

`Scripts/build-app.sh` expands this package without installing it and copies `expanded/Payload` into the app bundle at:

```text
Build/AppleContainerDesktop.app/Contents/Resources/container-cli
```

