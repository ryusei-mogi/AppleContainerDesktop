# Apple Container Desktop

[![CI](https://github.com/ryusei-mogi/AppleContainerDesktop/actions/workflows/ci.yml/badge.svg)](https://github.com/ryusei-mogi/AppleContainerDesktop/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/ryusei-mogi/AppleContainerDesktop)](https://github.com/ryusei-mogi/AppleContainerDesktop/releases)
[![License](https://img.shields.io/github/license/ryusei-mogi/AppleContainerDesktop)](LICENSE)

Apple Container Desktop is a native macOS SwiftUI app for Apple's [`container`](https://github.com/apple/container) runtime.

It gives Apple container users a desktop control surface for everyday container work while keeping the runtime boundary clean: the app shells out to Apple's official CLI instead of reimplementing container execution.

> Status: early open-source release. The current verified release is `v0.1.3` / build `4`. Downloadable artifacts are not yet Developer ID signed or notarized.

## What It Does

- Shows runtime health, CLI version, command history, and recent activity
- Runs, creates, starts, stops, kills, deletes, inspects, exports, and logs containers
- Supports CPU, memory, environment, DNS, network, port, volume, mount, tmpfs, runtime, capability, Rosetta, SSH agent, and virtualization settings
- Pulls, pushes, saves, loads, tags, inspects, deletes, and prunes images
- Offers a curated catalog of 100 popular images with compatibility guidance and ready-to-run defaults
- Creates, inspects, deletes, and prunes volumes and networks
- Starts, stops, deletes, and configures the image builder
- Manages registry logins, runtime system properties, disk usage, and diagnostics
- Provides a Command Center with GUI forms for every documented Apple `container` 0.12.1 leaf command and option
- Bundles Apple's signed `container` CLI payload into release app bundles

## Requirements

Runtime use:

- Apple Silicon Mac
- macOS 26 or newer for Apple's `container` runtime

Development:

- macOS 14 or newer for the app shell
- Xcode 26 / Swift 6 or newer
- GitHub CLI (`gh`) to download Apple's official `container` release package during app bundle builds

## Install

Download `AppleContainerDesktop-0.1.3.zip` from the [latest release](https://github.com/ryusei-mogi/AppleContainerDesktop/releases/latest), unzip it, and open `AppleContainerDesktop.app`.

Because current public artifacts are not notarized, macOS may require you to open the app from Finder with **Open** from the context menu.

## Build From Source

```sh
git clone https://github.com/ryusei-mogi/AppleContainerDesktop.git
cd AppleContainerDesktop
swift test
swift run
```

`swift run` uses the first available CLI in this order:

1. The custom path configured in Settings
2. The bundled app resource at `Contents/Resources/container-cli/bin/container`
3. The development vendor payload at `Vendor/apple-container/0.12.1/expanded/Payload`
4. `/usr/local/bin/container`, `/opt/homebrew/bin/container`, then `PATH`

To prepare the development vendor payload:

```sh
./Scripts/prepare-vendor-cli.sh
```

## Build the App Bundle

```sh
./Scripts/build-app.sh
open Build/AppleContainerDesktop.app
```

The build script downloads Apple's signed installer package if needed, expands it without installing it globally, and embeds the payload into:

```text
Build/AppleContainerDesktop.app/Contents/Resources/container-cli
```

## Release Packaging

```sh
./Scripts/check-oss-ready.sh
./Scripts/smoke-gui-refresh.sh
./Scripts/release-zip.sh
```

The distributable zip is written to `Build/AppleContainerDesktop-<version>.zip`.

`smoke-gui-refresh.sh` launches the built app, records the real bundled `container` CLI calls used by Dashboard refresh, and fails if unavailable machine-plugin commands or invalid `--format json` flag combinations reappear.

## Bundled Apple Runtime

This repository does not commit Apple's installer package or expanded runtime payload.

Current packaging target:

- Apple `container` version: `0.12.1`
- Source release: https://github.com/apple/container/releases/tag/0.12.1
- Asset: `container-0.12.1-installer-signed.pkg`

See [NOTICE](NOTICE) for attribution and [docs/CLI_COVERAGE.md](docs/CLI_COVERAGE.md) for the GUI command coverage model.

## Project Documentation

- [Installation](docs/INSTALL.md)
- [Quick start](docs/QUICK_START.md)
- [Troubleshooting](docs/TROUBLESHOOTING.md)
- [FAQ](docs/FAQ.md)
- [Known limitations](docs/KNOWN_LIMITATIONS.md)
- [Privacy](docs/PRIVACY.md)
- [Architecture](docs/ARCHITECTURE.md)
- [CLI coverage](docs/CLI_COVERAGE.md)
- [Contributing](CONTRIBUTING.md)
- [Security policy](SECURITY.md)
- [Support](SUPPORT.md)
- [Release and publishing checklist](PUBLISHING.md)
- [Release process](docs/RELEASE_PROCESS.md)
- [Signing and notarization](docs/SIGNING_AND_NOTARIZATION.md)
- [Roadmap](ROADMAP.md)
- [Changelog](CHANGELOG.md)

## Security

Please report vulnerabilities privately. Do not open public issues for security problems. See [SECURITY.md](SECURITY.md).

## License

Apple Container Desktop is licensed under the Apache License 2.0. See [LICENSE](LICENSE).

Apple's `container` project is also Apache-2.0 licensed. Release builds embed Apple's official signed runtime payload; see [NOTICE](NOTICE).
