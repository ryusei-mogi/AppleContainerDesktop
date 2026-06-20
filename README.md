# Apple Container Desktop

Apple Container Desktop is a native macOS SwiftUI app for Apple's [`container`](https://github.com/apple/container) runtime. It provides a Docker Desktop-style control surface while keeping the runtime itself delegated to Apple's official CLI.

The app bundle embeds Apple's signed `container` CLI payload during release builds, so end users do not need to install the CLI separately.

## Features

- Runtime dashboard with service health, version, and command history
- Container list, run, start, stop, kill, delete, logs, inspect, and exec
- Image pull, build, inspect, delete, and prune
- Volume and network create, inspect, delete, and prune
- Builder, registry, machine, diagnostics, and settings screens
- Command Center with spec-driven GUI forms for every documented `container 0.12.1` leaf command and option
- Bundled Apple `container` CLI with a configurable override path
- Native SwiftUI macOS interface

## Requirements

- Apple Silicon Mac
- macOS 26 for Apple's `container` runtime
- macOS 14+ to build and run the app shell
- Xcode 26 / Swift 6 or newer
- GitHub CLI (`gh`) for downloading the official Apple `container` package during app bundle builds

## Quick Start

```sh
git clone REPOSITORY_URL
cd AppleContainerDesktop
swift run
```

`swift run` can use a locally installed `container` CLI or the development vendor payload if you prepare it:

```sh
./Scripts/prepare-vendor-cli.sh
swift run
```

## Build the App

```sh
./Scripts/build-app.sh
open Build/AppleContainerDesktop.app
```

The build script downloads and expands Apple's official signed package when needed, then embeds the payload into:

```text
Build/AppleContainerDesktop.app/Contents/Resources/container-cli
```

The app searches for the CLI in this order:

1. Custom path from Settings
2. Bundled `Contents/Resources/container-cli/bin/container`
3. Development vendor payload under `Vendor/apple-container/0.12.1/expanded/Payload`
4. `/usr/local/bin/container`, `/opt/homebrew/bin/container`, then `PATH`

## Vendored Runtime

This repository does not commit Apple's installer package or expanded runtime payload. They are downloaded on demand by:

```sh
./Scripts/prepare-vendor-cli.sh
```

Current bundled runtime target:

- Apple `container` version: `0.12.1`
- Source: https://github.com/apple/container/releases/tag/0.12.1
- Asset: `container-0.12.1-installer-signed.pkg`

## Development

```sh
swift build
swift test
swift run
```

Before opening a pull request:

```sh
./Scripts/check-oss-ready.sh
```

## Packaging

Create a distributable zip:

```sh
./Scripts/release-zip.sh
```

The zip is written under `Build/`.

For repository publication steps, see [PUBLISHING.md](PUBLISHING.md).

## Security

Please report vulnerabilities privately. See [SECURITY.md](SECURITY.md).

## Contributing

Contributions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

This project is licensed under the Apache License 2.0. See [LICENSE](LICENSE).

Apple's `container` project is also Apache-2.0 licensed. The release build embeds Apple's official signed runtime payload; see [NOTICE](NOTICE).
