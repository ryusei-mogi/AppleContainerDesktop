# Contributing

Thanks for helping improve Apple Container Desktop.

## Development Setup

```sh
swift build
swift run
```

For app bundle testing with the bundled Apple `container` CLI:

```sh
./Scripts/prepare-vendor-cli.sh
./Scripts/build-app.sh
open Build/AppleContainerDesktop.app
```

## Pull Request Checklist

- Keep changes focused and easy to review.
- Run `./Scripts/check-oss-ready.sh` before opening a pull request.
- Update `README.md` when behavior or user-facing workflows change.
- Do not commit `Vendor/apple-container/*/*.pkg`, expanded payloads, `.build`, or `Build`.
- Prefer small SwiftUI components and keep shelling out to Apple's official CLI.

## Runtime Policy

This app wraps Apple's `container` CLI. It should not reimplement the runtime or depend on private Apple APIs.

When adding CLI features:

- Keep command construction explicit.
- Preserve command history and error output.
- Avoid destructive operations without clear labels.
- Keep the custom CLI path override working.

## License

By contributing, you agree that your contributions are licensed under the Apache License 2.0.
