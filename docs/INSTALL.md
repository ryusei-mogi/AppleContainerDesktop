# Installation

Apple Container Desktop is distributed as a macOS app bundle inside a zip archive.

## Requirements

- Apple Silicon Mac
- macOS 26 or newer for Apple's `container` runtime
- A user account allowed to start Apple's container services

The app shell can be built on macOS 14 or newer, but runtime functionality depends on Apple's `container` requirements.

## Download a Release

1. Open the [Releases page](https://github.com/ryusei-mogi/AppleContainerDesktop/releases).
2. Download `AppleContainerDesktop-0.1.2.zip` from the latest release.
3. Unzip the archive.
4. Move `AppleContainerDesktop.app` to `/Applications` if desired.
5. Open the app.

## First Launch on macOS

Current public artifacts are not Developer ID signed or notarized.

If macOS blocks the first launch:

1. Open Finder.
2. Control-click `AppleContainerDesktop.app`.
3. Choose **Open**.
4. Confirm the launch prompt.

This bypass is only needed because the current artifact is unsigned. See [SIGNING_AND_NOTARIZATION.md](SIGNING_AND_NOTARIZATION.md) for the planned release hardening path.

## Bundled CLI

Release app bundles include Apple's official signed `container` runtime payload at:

```text
AppleContainerDesktop.app/Contents/Resources/container-cli
```

The app does not require a globally installed `container` binary. You can still override the CLI path from Settings.

## Build From Source

```sh
git clone https://github.com/ryusei-mogi/AppleContainerDesktop.git
cd AppleContainerDesktop
swift test
swift run
```

To build a full `.app` bundle:

```sh
./Scripts/build-app.sh
open Build/AppleContainerDesktop.app
```

The build script downloads Apple's official signed `container` package if needed.

## Uninstall

Delete the app bundle.

Optional local state cleanup:

```sh
rm -rf "$HOME/Library/Application Support/AppleContainerDesktop"
rm -rf "$HOME/Library/Logs/AppleContainerDesktop"
rm -f "$HOME/Library/Preferences/local.mogir.AppleContainerDesktop.plist"
```

Apple `container` runtime state outside the app-specific roots is owned by Apple's runtime tooling. Do not remove runtime data unless you understand the impact.
